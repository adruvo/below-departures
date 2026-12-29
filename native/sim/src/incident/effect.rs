//! The closed list of what can happen to a day. Incidents, answers and stories are made of these; a new
//! thing somebody wants is a combination, and only a really new one is a variant here.

use serde::{Deserialize, Serialize};

use crate::bag::{Bag, BagKind};
use crate::flight::{Arrival, FLAGGED_PERCENT, Flight};
use crate::grid::Cell;
use crate::incident::question::Target;
use crate::rng::Rng;
use crate::units::seconds;

/// Between two bags of a flight when the desks open again, and between two people of a crowd.
pub(super) const RUSH_TICKS: u32 = 5;
pub(super) const CROWD_TICKS: u32 = 7;

/// What is wanted. Whoever is not named is chosen so that the day can still be won.
#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(tag = "do", rename_all = "snake_case", deny_unknown_fields)]
pub enum EffectDef {
    /// A flight opens and closes later, and those behind it at its gate make room. Without a flight all
    /// that would open in the second half of the day, or from now on.
    Later {
        seconds: u32,
        #[serde(default, skip_serializing_if = "Option::is_none")]
        flight: Option<u8>,
    },
    OtherGate {
        #[serde(default, skip_serializing_if = "Option::is_none")]
        flight: Option<u8>,
        #[serde(default, skip_serializing_if = "Option::is_none")]
        stand: Option<u8>,
    },
    /// One of the belts that most of the bags need stands still.
    StopBelt {
        seconds: u32,
        #[serde(default, skip_serializing_if = "Option::is_none")]
        cell: Option<Cell>,
    },
    /// Nobody checks in at a hall, and then everybody who has waited.
    CloseDesks {
        seconds: u32,
        #[serde(default, skip_serializing_if = "Option::is_none")]
        hall: Option<u8>,
    },
    /// So many come at once, or in a big plane this part of its passengers.
    Crowd {
        bags: u32,
        #[serde(default, skip_serializing_if = "Option::is_none")]
        share: Option<u32>,
        #[serde(default, skip_serializing_if = "Option::is_none")]
        flight: Option<u8>,
    },
    /// So many of a flight who have not checked in yet stay away.
    Fewer {
        bags: u32,
        #[serde(default, skip_serializing_if = "Option::is_none")]
        flight: Option<u8>,
    },
    /// Everybody of a flight who has not checked in yet comes sooner.
    Sooner {
        seconds: u32,
        #[serde(default, skip_serializing_if = "Option::is_none")]
        flight: Option<u8>,
    },
    /// Somebody carries bags of one flight from a belt to its gate.
    Carry {
        bags: u32,
        seconds: u32,
        #[serde(default, skip_serializing_if = "Option::is_none")]
        cell: Option<Cell>,
    },
    /// A belt runs twice as fast, and a dead motor on it lives again.
    Rush {
        seconds: u32,
        #[serde(default, skip_serializing_if = "Option::is_none")]
        cell: Option<Cell>,
    },
    /// Somebody sits down on a belt, and nothing passes.
    Sit {
        seconds: u32,
        #[serde(default, skip_serializing_if = "Option::is_none")]
        cell: Option<Cell>,
    },
    /// No cart sets out over a road between two seconds of the day.
    CloseRoad {
        road: u8,
        from: u32,
        until: u32,
    },
    /// A belt runs on another wire and takes nothing of the power here.
    Spare {
        seconds: u32,
        #[serde(default, skip_serializing_if = "Option::is_none")]
        cell: Option<Cell>,
    },
    /// So many percent of the usual power for a while.
    Power {
        seconds: u32,
        percent: u32,
    },
    /// The last bag of a flight has a ribbon. What becomes of it is remembered, see [`End`].
    Bring {
        flight: u8,
        bag: BagKind,
        /// Seconds after everybody else of that flight. Without a word right behind them.
        #[serde(default, skip_serializing_if = "Option::is_none")]
        later: Option<u32>,
    },
    /// Paid by somebody, or by the player when it is less than nothing.
    Money {
        amount: i32,
    },
    Stamps {
        count: u32,
    },
    /// Something the airport remembers.
    Flag {
        flag: String,
    },
}

/// Where the bag with the ribbon ended, remembered under the name of the incident.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum End {
    /// In its plane.
    Home,
    /// In the lost and found before the door closed.
    Kept,
    Missed,
}

impl End {
    pub const ALL: [Self; 3] = [End::Home, End::Kept, End::Missed];

    /// The flag for a bag that `incident` brought.
    pub fn flag(self, incident: &str) -> String {
        let end = match self {
            End::Home => "home",
            End::Kept => "kept",
            End::Missed => "missed",
        };
        format!("{incident}_{end}")
    }
}

/// The same with whom and when. Times are ticks of the day.
#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(tag = "do", rename_all = "snake_case")]
pub enum Effect {
    /// Every flight that would open after `from`, or this one alone.
    Later {
        flight: Option<u8>,
        from: u32,
        delay: u32,
    },
    OtherGate {
        flight: u8,
        from: u8,
        to: u8,
    },
    /// Nobody knows the belt before the morning. None again when it was mended.
    StopBelt {
        cell: Option<Cell>,
        at: u32,
        until: u32,
    },
    CloseDesks {
        hall: u8,
        from: u32,
        until: u32,
    },
    Crowd {
        flight: u8,
        at: u32,
        bags: u32,
    },
    Fewer {
        flight: u8,
        from: u32,
        bags: u32,
    },
    Sooner {
        flight: u8,
        from: u32,
        by: u32,
    },
    /// Until then the bags are in their hands.
    Carry {
        flight: u8,
        cell: Cell,
        until: u32,
        most: u32,
        #[serde(default)]
        bags: Vec<Bag>,
    },
    Rush {
        cell: Cell,
        until: u32,
    },
    Sit {
        cell: Cell,
        until: u32,
    },
    CloseRoad {
        road: u8,
        from: u32,
        until: u32,
    },
    Spare {
        cell: Cell,
        until: u32,
    },
    Power {
        percent: u32,
        until: u32,
    },
    Bring {
        flight: u8,
        bag: BagKind,
        /// Seconds after everybody else of that flight. Without a word right behind them.
        #[serde(default, skip_serializing_if = "Option::is_none")]
        later: Option<u32>,
    },
    Money {
        amount: i32,
    },
    Stamps {
        count: u32,
    },
    Flag {
        flag: String,
    },
}

/// An effect on the day that is on the board.
#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct Active {
    /// The incident it belongs to.
    pub by: String,
    /// Its own stream of chance. Counted up over the day, so that one that is gone moves no other.
    pub number: u32,
    #[serde(flatten)]
    pub effect: Effect,
}

impl Effect {
    /// The one flight it is about, if it is about one.
    pub(crate) fn flight(&self) -> Option<u8> {
        match self {
            Effect::OtherGate { flight, .. }
            | Effect::Crowd { flight, .. }
            | Effect::Fewer { flight, .. }
            | Effect::Sooner { flight, .. }
            | Effect::Carry { flight, .. }
            | Effect::Bring { flight, .. } => Some(*flight),
            Effect::Later { flight, .. } => *flight,
            _ => None,
        }
    }
}

impl EffectDef {
    /// Whoever it does not name itself is the one the player points at.
    pub(super) fn on(mut self, target: Target) -> Self {
        match &mut self {
            EffectDef::Later { flight, .. }
            | EffectDef::OtherGate { flight, .. }
            | EffectDef::Fewer { flight, .. }
            | EffectDef::Sooner { flight, .. }
            | EffectDef::Crowd { flight, .. } => *flight = flight.or(target.flight),
            EffectDef::CloseDesks { hall, .. } => *hall = hall.or(target.hall),
            EffectDef::StopBelt { cell, .. }
            | EffectDef::Carry { cell, .. }
            | EffectDef::Rush { cell, .. }
            | EffectDef::Spare { cell, .. }
            | EffectDef::Sit { cell, .. } => *cell = cell.or(target.cell),
            EffectDef::CloseRoad { .. }
            | EffectDef::Bring { .. }
            | EffectDef::Power { .. }
            | EffectDef::Money { .. }
            | EffectDef::Stamps { .. }
            | EffectDef::Flag { .. } => {}
        }
        self
    }

    /// The effect when it does not need a day and nobody to hit.
    pub(crate) fn at_once(&self) -> Option<Effect> {
        match self {
            EffectDef::Money { amount } => Some(Effect::Money { amount: *amount }),
            EffectDef::Stamps { count } => Some(Effect::Stamps { count: *count }),
            EffectDef::Flag { flag } => Some(Effect::Flag { flag: flag.clone() }),
            _ => None,
        }
    }

    /// What the player has to have in the till for it.
    pub(super) fn price(&self) -> u32 {
        if let EffectDef::Money { amount } = self { amount.min(&0).unsigned_abs() } else { 0 }
    }
}

impl Effect {
    /// The flight that leaves from another gate than on the days before.
    pub const fn moved_flight(&self) -> Option<u8> {
        if let Effect::OtherGate { flight, .. } = self { Some(*flight) } else { None }
    }

    /// Whether the day of a flight has to be planned again.
    pub(super) const fn changes_flights(&self) -> bool {
        match self {
            Effect::Later { .. }
            | Effect::OtherGate { .. }
            | Effect::CloseDesks { .. }
            | Effect::Crowd { .. }
            | Effect::Fewer { .. }
            | Effect::Sooner { .. }
            | Effect::Bring { .. } => true,
            Effect::StopBelt { .. }
            | Effect::Carry { .. }
            | Effect::Rush { .. }
            | Effect::Sit { .. }
            | Effect::Spare { .. }
            | Effect::Power { .. }
            | Effect::CloseRoad { .. }
            | Effect::Money { .. }
            | Effect::Stamps { .. }
            | Effect::Flag { .. } => false,
        }
    }

    /// Changes the day of a flight. `rng` belongs to this flight, day and effect.
    pub(super) fn change(&self, id: u8, flight: &mut Flight, security: bool, rng: &mut Rng) {
        match *self {
            Effect::Later { flight: None, from, delay } if flight.open >= from => {
                flight.open += delay;
                flight.close += delay;
                if flight.announced > 0 {
                    flight.announced += delay;
                }
                flight.land_later(delay);
            }
            // Its door may be open already.
            Effect::Later { flight: Some(late), from, delay } if late == id => {
                flight.close += delay;
                if flight.open >= from {
                    flight.open += delay;
                    flight.land_later(delay);
                }
                if flight.announced > from {
                    flight.announced += delay;
                }
            }
            Effect::OtherGate { flight: moved, to, .. } if moved == id => flight.stand = to,
            Effect::CloseDesks { hall, from, until } if hall == flight.source => {
                let waiting = flight
                    .arrivals
                    .iter_mut()
                    .filter(|bag| bag.source == hall && (from..until).contains(&bag.tick));
                for (bag, tick) in waiting.zip((until..).step_by(RUSH_TICKS as usize)) {
                    bag.tick = tick;
                }
                flight.arrivals.sort_by_key(|bag| bag.tick);
            }
            Effect::Crowd { flight: theirs, at, bags } if theirs == id => {
                let ticks = (at..).step_by(CROWD_TICKS as usize).take(bags as usize);
                flight.arrivals.extend(ticks.map(|tick| Arrival {
                    tick,
                    kind: BagKind::Duffel,
                    priority: false,
                    flagged: security && rng.percent(FLAGGED_PERCENT),
                    team: true,
                    marked: false,
                    source: flight.source,
                }));
                flight.arrivals.sort_by_key(|bag| bag.tick);
            }
            Effect::Fewer { flight: theirs, from, bags } if theirs == id => {
                let first = flight.arrivals.partition_point(|bag| bag.tick < from);
                let left = flight.arrivals.len().saturating_sub(bags as usize).max(first);
                flight.arrivals.truncate(left);
            }
            Effect::Sooner { flight: theirs, from, by } if theirs == id => {
                let mut free = from;
                for bag in flight.arrivals.iter_mut().filter(|bag| bag.tick >= from) {
                    bag.tick = (bag.tick.saturating_sub(by)).max(free);
                    free = bag.tick + RUSH_TICKS;
                }
            }
            Effect::Bring { flight: theirs, bag, later } if theirs == id => {
                let last = flight.arrivals.last().map_or(0, |last| last.tick);
                let behind = later.map_or(CROWD_TICKS, seconds);
                flight.arrivals.push(Arrival {
                    tick: last + behind,
                    kind: bag,
                    priority: false,
                    flagged: false,
                    team: false,
                    marked: true,
                    source: flight.source,
                });
            }
            _ => {}
        }
    }
}
