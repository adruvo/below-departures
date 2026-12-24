//! What goes wrong tomorrow. It is known the night before, so that nobody is taken by surprise,
//! and every kind has an answer that can be built.
//!
//! | Trouble | What happens | The answer |
//! | --- | --- | --- |
//! | fog | planes come and leave later, bags do not | room to wait: racks, long branches |
//! | gate change | a flight leaves from another stand | a new rule and a way to that stand |
//! | motor | a belt smokes from the morning and stops later | replace it, or a way around it |
//! | strike | no desk works for a while, then all bags come at once | a second way, racks |
//! | team | a football team checks in all at once | a splitter, a faster belt |

use serde::{Deserialize, Serialize};

use crate::bag::BagKind;
use crate::content::{Content, FlightDef};
use crate::event::{Event, Stage};
use crate::flight::{Arrival, Flight, GROUND_TICKS};
use crate::grid::Cell;
use crate::line::{LineId, NO_LINE};
use crate::rng::Rng;
use crate::units::seconds;
use crate::world::World;

/// Planes leave this much later in fog.
const FOG_TICKS: u32 = seconds(24);
/// How long a broken motor stands still when nobody replaces the belt.
const REPAIR_TICKS: u32 = seconds(40);
/// Bags that came down so long before a motor stops may still be on its belt.
const MOTOR_LEAD_TICKS: u32 = seconds(20);
const STRIKE_TICKS: u32 = seconds(30);
/// Between two bags of a flight when the desks open again.
const RUSH_TICKS: u32 = 5;
/// Between two players of a team.
const PLAYER_TICKS: u32 = 7;
/// What has to be left until the door closes after all of a rush is checked in.
const FAIR_TICKS: u32 = seconds(25);
/// The smallest team, and the share of the flight a team in a bigger plane is.
const TEAM: u32 = 15;
const TEAM_SHARE: u32 = 4;

#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum TroubleKind {
    Fog,
    GateChange,
    Motor,
    Strike,
    Team,
}

/// When an airport has trouble, and which.
#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Troubles {
    pub from_day: u32,
    /// Days from one to the next.
    pub every: u32,
    /// They take turns in this order.
    pub kinds: Vec<TroubleKind>,
}

/// Times are ticks of the day.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(tag = "what", rename_all = "snake_case")]
pub enum Trouble {
    /// Every flight that would open after `from` opens and closes `delay` later.
    Fog {
        from: u32,
        delay: u32,
    },
    GateChange {
        flight: u8,
        from: u8,
        to: u8,
    },
    Motor {
        at: u32,
        until: u32,
    },
    Strike {
        hall: u8,
        from: u32,
        until: u32,
    },
    Team {
        flight: u8,
        at: u32,
        bags: u32,
    },
}

impl Trouble {
    /// The flight that leaves from another gate than on the days before.
    pub const fn moved_flight(self) -> Option<u8> {
        match self {
            Trouble::GateChange { flight, .. } => Some(flight),
            _ => None,
        }
    }

    pub const fn kind(self) -> TroubleKind {
        match self {
            Trouble::Fog { .. } => TroubleKind::Fog,
            Trouble::GateChange { .. } => TroubleKind::GateChange,
            Trouble::Motor { .. } => TroubleKind::Motor,
            Trouble::Strike { .. } => TroubleKind::Strike,
            Trouble::Team { .. } => TroubleKind::Team,
        }
    }

    /// Changes the day of a flight. `rng` belongs to this flight and day.
    fn change(self, id: u8, flight: &mut Flight, security: bool, rng: &mut Rng) {
        match self {
            Trouble::Fog { from, delay } if flight.open >= from => {
                flight.open += delay;
                flight.close += delay;
                if flight.announced > 0 {
                    flight.announced += delay;
                }
            }
            Trouble::GateChange { flight: changed, to, .. } if changed == id => flight.stand = to,
            Trouble::Strike { hall, from, until } if hall == flight.source => {
                let waiting = flight
                    .arrivals
                    .iter_mut()
                    .filter(|bag| bag.source == hall && (from..until).contains(&bag.tick));
                for (bag, tick) in waiting.zip((until..).step_by(RUSH_TICKS as usize)) {
                    bag.tick = tick;
                }
                flight.arrivals.sort_by_key(|bag| bag.tick);
            }
            Trouble::Team { flight: theirs, at, bags } if theirs == id => {
                let ticks = (at..).step_by(PLAYER_TICKS as usize).take(bags as usize);
                flight.arrivals.extend(ticks.map(|tick| Arrival {
                    tick,
                    kind: BagKind::Duffel,
                    priority: false,
                    flagged: security && rng.percent(crate::flight::FLAGGED_PERCENT),
                    team: true,
                    source: flight.source,
                }));
                flight.arrivals.sort_by_key(|bag| bag.tick);
            }
            _ => {}
        }
    }
}

/// A belt whose motor gives up at `at`.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct Failing {
    pub cell: Cell,
    pub at: u32,
    pub until: u32,
}

impl World {
    /// Draws the trouble of the coming day. All its flights have to be on the board already.
    pub(crate) fn draw_trouble(&self) -> Option<Trouble> {
        let troubles = self.content.airport.troubles.as_ref()?;
        let since = self.books.day.checked_sub(troubles.from_day)?;
        if !since.is_multiple_of(troubles.every) {
            return None;
        }
        let turn = (since / troubles.every) as usize;
        let mut rng = Rng::stream(self.seed, &[4, u64::from(self.books.day)]);
        // A kind that finds nobody to trouble today leaves its turn to the next.
        let kinds = troubles.kinds.iter().cycle().skip(turn % troubles.kinds.len());
        kinds.take(troubles.kinds.len()).find_map(|kind| self.find_trouble(*kind, &mut rng))
    }

    fn find_trouble(&self, kind: TroubleKind, rng: &mut Rng) -> Option<Trouble> {
        let content = &self.content;
        let mut opens: Vec<u32> = self.flights.active().map(|(_, flight)| flight.open).collect();
        opens.sort_unstable();
        let middle = *opens.get(opens.len() / 2)?;
        let defs = &content.airport.flights;
        let mut found: Vec<Trouble> = match kind {
            TroubleKind::Fog => {
                vec![Trouble::Fog { from: middle.saturating_sub(GROUND_TICKS), delay: FOG_TICKS }]
            }
            TroubleKind::Motor => vec![Trouble::Motor { at: middle, until: middle + REPAIR_TICKS }],
            TroubleKind::GateChange => self.gate_changes(),
            TroubleKind::Strike => self
                .flights
                .active()
                .flat_map(|(id, flight)| {
                    let (first, last) = desk_ticks(&defs[id as usize]);
                    let starts = (0..4).map(move |part| first + (last - first) * part / 6);
                    starts.map(|from| (flight.source, from))
                })
                .map(|(hall, from)| Trouble::Strike { hall, from, until: from + STRIKE_TICKS })
                .filter(|strike| is_fair_strike(*strike, content))
                .collect(),
            TroubleKind::Team => self
                .flights
                .active()
                .map(|(id, _)| {
                    let def = &defs[id as usize];
                    let (first, last) = desk_ticks(def);
                    let bags = (def.bags / TEAM_SHARE).max(TEAM);
                    Trouble::Team { flight: id, at: first + (last - first) / 2, bags }
                })
                .filter(|team| {
                    let Trouble::Team { flight, at, bags } = team else { return false };
                    at + bags * PLAYER_TICKS + FAIR_TICKS <= self.flights.get(*flight).close
                })
                .collect(),
        };
        rng.shuffle(&mut found);
        found.pop()
    }

    /// Every flight with every stand it could go to: one the player can reach, where no other
    /// flight of tomorrow is in the way. If a contract signed later tonight brings one, the change
    /// is called off, see [`World::deal_gates`].
    fn gate_changes(&self) -> Vec<Trouble> {
        let is_free = |id: u8, stand: u8| self.is_reachable(stand) && self.flights.fits(id, stand);
        self.flights
            .active()
            .filter(|(_, flight)| flight.announced == 0)
            .flat_map(|(id, flight)| {
                let pier = self.content.pier_of(flight.stand).into_iter();
                let others = pier.filter(move |stand| *stand != flight.stand);
                others.map(move |stand| (id, flight.stand, stand))
            })
            .filter(|(id, _, stand)| is_free(*id, *stand))
            .map(|(flight, from, to)| Trouble::GateChange { flight, from, to })
            .collect()
    }

    /// Changes the day of a flight that was just put on the board.
    pub(crate) fn trouble_flight(&mut self, id: u8) {
        let Some(trouble) = self.trouble else { return };
        let mut rng = Rng::stream(self.seed, &[5, u64::from(self.books.day), u64::from(id)]);
        let security = self.content.airport.security;
        trouble.change(id, self.flights.get_mut(id), security, &mut rng);
    }

    /// The flight whose stand is not for the player to choose today.
    pub fn is_gate_fixed(&self, id: u8) -> bool {
        self.trouble.and_then(Trouble::moved_flight) == Some(id)
    }

    /// The morning of a day with a bad motor: one belt begins to smoke, and it is one of those that
    /// most of the bags need while it stands still.
    pub(crate) fn pick_failing_belt(&mut self) {
        self.failing = None;
        let Some(Trouble::Motor { at, until }) = self.trouble else { return };
        let mut belts = self.busy_belts(at.saturating_sub(MOTOR_LEAD_TICKS), until);
        Rng::stream(self.seed, &[6, u64::from(self.books.day)]).shuffle(&mut belts);
        let Some(cell) = belts.pop() else { return };
        self.failing = Some(Failing { cell, at, until });
        self.tell(TroubleKind::Motor, Stage::Soon, cell);
    }

    /// Says when trouble begins and ends, and mends the motor in the end.
    pub(crate) fn watch_trouble(&mut self) {
        let now = self.flights.now;
        if let Some(failing) = self.failing {
            if now == failing.at {
                self.tell(TroubleKind::Motor, Stage::Begins, failing.cell);
            } else if now >= failing.until {
                self.mend(failing.cell);
            }
        }
        let place = |opening: &crate::content::Opening| opening.cell;
        let airport = &self.content.airport;
        let (kind, from, until, cell) = match self.trouble {
            Some(Trouble::Fog { from, .. }) => (TroubleKind::Fog, from, None, Cell::default()),
            Some(Trouble::Strike { hall, from, until }) => {
                let cell = place(&airport.sources[usize::from(hall)]);
                (TroubleKind::Strike, from, Some(until), cell)
            }
            Some(Trouble::Team { flight, at, bags }) => {
                let hall = self.flights.get(flight).source;
                let cell = place(&airport.sources[usize::from(hall)]);
                (TroubleKind::Team, at, Some(team_until(at, bags)), cell)
            }
            _ => return,
        };
        if now == from {
            self.tell(kind, Stage::Begins, cell);
        } else if Some(now) == until {
            self.tell(kind, Stage::Ends, cell);
        }
    }

    /// Whether nothing more comes of the trouble of today, so that nobody has to be warned.
    pub fn is_trouble_over(&self) -> bool {
        let now = self.flights.now;
        match self.trouble {
            None => true,
            // Planes stay late for the whole day.
            Some(Trouble::Fog { .. }) => false,
            Some(Trouble::GateChange { flight, .. }) => now >= self.flights.get(flight).close,
            // The night before nobody knows yet which belt it will be.
            Some(Trouble::Motor { .. }) => now > 0 && self.failing.is_none(),
            Some(Trouble::Strike { until, .. }) => now >= until,
            Some(Trouble::Team { at, bags, .. }) => now >= team_until(at, bags),
        }
    }

    /// The belt on `cell` has a new motor.
    pub(crate) fn mend(&mut self, cell: Cell) {
        if self.is_failing(cell) {
            self.failing = None;
            self.tell(TroubleKind::Motor, Stage::Ends, cell);
        }
    }

    pub(crate) fn is_failing(&self, cell: Cell) -> bool {
        self.failing.is_some_and(|failing| failing.cell == cell)
    }

    /// The line that stands still because its motor is broken.
    pub(crate) fn stopped_line(&self) -> LineId {
        let broken = self.failing.filter(|failing| failing.at <= self.flights.now);
        broken
            .and_then(|failing| self.layout.part_at(failing.cell))
            .and_then(|part| part.lines.iter().copied().find(|line| *line != NO_LINE))
            .unwrap_or(NO_LINE)
    }

    fn tell(&mut self, what: TroubleKind, stage: Stage, cell: Cell) {
        self.events.push(Event::Trouble { what, stage, cell });
    }
}

/// When the last player of a team has checked in.
const fn team_until(at: u32, bags: u32) -> u32 {
    at + bags * PLAYER_TICKS
}

fn desk_ticks(def: &FlightDef) -> (u32, u32) {
    (seconds(def.checkin.0), seconds(def.checkin.1))
}

/// Every flight of the hall, signed or not, gets its bags in time after the desks open again.
fn is_fair_strike(strike: Trouble, content: &Content) -> bool {
    let Trouble::Strike { hall, from, until } = strike else { return false };
    content.airport.flights.iter().filter(|def| def.source == hall).all(|def| {
        let (first, last) = desk_ticks(def);
        let is_hit = first < until && from < last;
        // Bags do not come evenly, there may be some more than the average.
        let waiting = def.bags * (until - from) * 13 / 10 / (last - first);
        !is_hit || until + waiting * RUSH_TICKS + FAIR_TICKS <= seconds(def.close)
    })
}
