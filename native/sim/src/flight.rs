//! Flights of the day: when their chutes open and close, and when each of their bags comes down.

use serde::{Deserialize, Serialize};

use crate::bag::{BagKind, Nature};
use crate::books::Books;
use crate::books::endless::grown;
use crate::content::{Content, FlightDef};
use crate::gates::Berth;
use crate::rng::Rng;
use crate::units::seconds;

/// The plane is on its stand this long before the chute opens and after it closes.
pub const GROUND_TICKS: u32 = seconds(6);

#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Arrival {
    pub tick: u32,
    pub kind: BagKind,
    pub priority: bool,
    pub flagged: bool,
    /// Belongs to a football team.
    pub team: bool,
    /// The one bag with a ribbon.
    pub marked: bool,
    /// The opening it comes down at: the hall of its flight, or a hatch of the apron.
    pub source: u8,
}

#[derive(Clone, Debug)]
pub struct Flight {
    /// Flies today.
    pub active: bool,
    /// Has landed here: its bags go from the hatch to the people who wait for them.
    pub homeward: bool,
    pub airline: String,
    pub source: u8,
    pub stand: u8,
    /// Nobody below knows the stand before this tick.
    pub announced: u32,
    pub open: u32,
    pub close: u32,
    /// Bags of the day in the order they come down.
    pub arrivals: Vec<Arrival>,
    pub next: usize,
    pub loaded: u32,
    pub lost: u32,
    /// Ticks its delivered bags spent below, summed.
    pub travel: u64,
    pub berth: Berth,
    /// Another flight whose signs are meant for this one too.
    pub like: Option<u8>,
}

/// What a save keeps of a flight; the arrivals come from the seed.
#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct FlightState {
    pub stand: u8,
    pub next: usize,
    pub loaded: u32,
    pub lost: u32,
    pub travel: u64,
    #[serde(default)]
    pub berth: Berth,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize)]
#[serde(rename_all = "snake_case")]
pub enum Phase {
    /// Not flying today.
    Off,
    /// The stand is empty.
    Expected,
    /// The plane is there, the chute is still shut.
    Arrived,
    Open,
    /// Doors closed, about to leave.
    Closed,
    Gone,
}

#[derive(Clone, Debug, Default)]
pub struct Flights {
    pub list: Vec<Flight>,
    /// Tick of the day.
    pub now: u32,
}

impl Flight {
    /// Does not fly, until a contract puts it on the board again. Its stand stays as it was.
    pub(crate) fn cancel(&mut self) {
        self.active = false;
        self.arrivals.clear();
        (self.next, self.loaded, self.lost, self.travel) = (0, 0, 0, 0);
    }
}

impl Flight {
    /// Whoever comes home brings the bags along.
    pub(crate) fn land_later(&mut self, delay: u32) {
        if self.homeward {
            self.arrivals.iter_mut().for_each(|bag| bag.tick += delay);
        }
    }

    /// Bags between the desk and the door.
    pub fn inside(&self) -> u32 {
        (self.next as u32).saturating_sub(self.loaded + self.lost)
    }
}

impl Flights {
    /// An airport opens with the timetable as it is printed.
    pub fn new(content: &Content) -> Self {
        let first = content.airport.signed.iter().filter_map(|id| content.contract(id));
        let first: Vec<&String> = first.flat_map(|contract| &contract.flights).collect();
        let list = content
            .airport
            .flights
            .iter()
            .map(|def| Flight {
                like: None,
                active: false,
                homeward: content.airport.stands[usize::from(def.stand)].reclaim,
                airline: def.airline.clone(),
                source: def.source,
                stand: def.stand,
                announced: 0,
                open: seconds(def.open),
                close: seconds(def.close),
                arrivals: Vec::new(),
                next: 0,
                loaded: 0,
                lost: 0,
                travel: 0,
                berth: if first.contains(&&def.code) { Berth::Dealt } else { Berth::New },
            })
            .collect();
        Self { list, now: 0 }
    }

    /// Fills the day of flight `id`. The same seed and day give the same bags.
    pub fn schedule(&mut self, content: &Content, id: u8, seed: u64, books: &Books) {
        let def = &content.airport.flights[id as usize];
        let flight = &mut self.list[id as usize];
        flight.active = true;
        flight.source = def.source;
        flight.like = def.like.as_ref().and_then(|code| content.flight_id(code));
        flight.open = seconds(def.open);
        flight.close = seconds(def.close);
        flight.announced =
            def.announce.map_or(0, |before| flight.open.saturating_sub(seconds(before)));
        flight.arrivals = arrivals(content, id, seed, books);
        flight.next = 0;
        flight.loaded = 0;
        flight.lost = 0;
        flight.travel = 0;
    }

    pub fn get(&self, id: u8) -> &Flight {
        &self.list[id as usize]
    }

    pub fn get_mut(&mut self, id: u8) -> &mut Flight {
        &mut self.list[id as usize]
    }

    /// Whether a sign with these flights on it leads the bags of this one.
    pub fn is_named(&self, id: u8, on_sign: &[u8]) -> bool {
        let like = self.list.get(usize::from(id)).and_then(|flight| flight.like);
        on_sign.contains(&id) || like.is_some_and(|like| on_sign.contains(&like))
    }

    pub fn active(&self) -> impl Iterator<Item = (u8, &Flight)> {
        self.list
            .iter()
            .enumerate()
            .filter(|(_, flight)| flight.active)
            .map(|(id, flight)| (id as u8, flight))
    }

    pub fn airline(&self, id: u8) -> Option<&String> {
        self.list.get(id as usize).map(|flight| &flight.airline)
    }

    /// The plane of the same airline whose door closes next.
    pub fn next_of_airline(&self, id: u8) -> Option<u8> {
        let airline = self.airline(id)?;
        let others = self.active().filter(|(other, flight)| {
            *other != id && flight.airline == *airline && flight.close > self.now
        });
        others.min_by_key(|(other, flight)| (flight.close, *other)).map(|(other, _)| other)
    }

    /// The gate of a flight, once it is on the board.
    pub fn known_gate(&self, id: u8) -> Option<u8> {
        let flight = self.list.get(id as usize)?;
        (flight.active && self.now >= flight.announced).then_some(flight.stand)
    }

    /// Whether bags of a flight should not come to its gate yet: it opens in more than `lead`
    /// seconds, or nobody knows which one it is.
    pub fn is_waiting(&self, id: u8, lead: u32) -> bool {
        let flight = self.get(id);
        self.is_early(id)
            && (self.now + seconds(lead) < flight.open || self.known_gate(id).is_none())
    }

    pub fn is_early(&self, id: u8) -> bool {
        let flight = self.get(id);
        flight.active && self.now < flight.open
    }

    pub fn is_late(&self, id: u8) -> bool {
        let flight = self.get(id);
        !flight.active || self.now >= flight.close
    }

    /// Whether a bag so many ticks away from its gate cannot make it any more.
    pub fn is_lost_cause(&self, id: u8, ticks: u32) -> bool {
        self.ticks_to_close(id).is_none_or(|left| left < ticks)
    }

    /// `None` once the door is closed.
    pub fn ticks_to_close(&self, id: u8) -> Option<u32> {
        let flight = self.get(id);
        (flight.active && self.now < flight.close).then(|| flight.close - self.now)
    }

    /// The flight that loads at a stand right now.
    pub fn open_at(&self, stand: u8) -> Option<u8> {
        self.active()
            .find(|(_, flight)| {
                flight.stand == stand && flight.open <= self.now && self.now < flight.close
            })
            .map(|(id, _)| id)
    }

    /// The flight that loads at a stand now or next.
    pub fn next_at(&self, stand: u8) -> Option<u8> {
        self.active()
            .filter(|(_, flight)| flight.stand == stand && self.now < flight.close)
            .min_by_key(|(_, flight)| flight.open)
            .map(|(id, _)| id)
    }

    pub fn phase(&self, id: u8) -> Phase {
        let flight = self.get(id);
        if !flight.active {
            Phase::Off
        } else if self.now + GROUND_TICKS < flight.open {
            Phase::Expected
        } else if self.now < flight.open {
            Phase::Arrived
        } else if self.now < flight.close {
            Phase::Open
        } else if self.now < flight.close + GROUND_TICKS {
            Phase::Closed
        } else {
            Phase::Gone
        }
    }

    /// Flights whose passengers still stand at a desk of this airport some time today.
    pub(crate) fn checked_in_here(&self) -> impl Iterator<Item = (u8, &Flight)> {
        self.active().filter(|(_, flight)| !flight.homeward)
    }

    /// Whether `id` could load at `stand` without meeting another flight there.
    pub fn fits(&self, id: u8, stand: u8) -> bool {
        let mut others =
            self.active().filter(|(other, flight)| *other != id && flight.stand == stand);
        others.all(|(other, _)| self.fits_beside(id, other))
    }

    /// Whether two flights could leave from the same gate, one after the other.
    pub fn fits_beside(&self, id: u8, other: u8) -> bool {
        let (one, two) = (self.get(id), self.get(other));
        two.close <= one.open || one.close <= two.open
    }
}

/// Bags come in a hump: few at first, most in the middle, some at the last minute.
fn arrivals(content: &Content, id: u8, seed: u64, books: &Books) -> Vec<Arrival> {
    let def = &content.airport.flights[id as usize];
    let security = content.airport.security;
    let odd = def.odd.unwrap_or(FLAGGED_PERCENT);
    let mut rng = Rng::stream(seed, &[1, u64::from(books.day), u64::from(id)]);
    let (first, last) = (seconds(def.checkin.0), seconds(def.checkin.1));
    let mut arrivals: Vec<Arrival> = (0..grown(def.bags, books.endless.growth))
        .map(|_| {
            let span = last - first;
            let tick = first + (rng.below(span) + rng.below(span)) / 2;
            let kind = pick_kind(def, &mut rng);
            let nature = content.bag(kind).nature;
            Arrival {
                tick,
                kind,
                priority: rng.percent(def.priority),
                flagged: security && (rng.percent(odd) || nature == Nature::Sealed),
                team: false,
                marked: false,
                source: def.source,
            }
        })
        .collect();
    for transfer in &def.transfers {
        let first = seconds(transfer.at);
        arrivals.extend((0..grown(transfer.bags, books.endless.growth)).map(|_| Arrival {
            tick: first + rng.below(TRANSFER_TICKS),
            kind: pick_kind(def, &mut rng),
            priority: true,
            flagged: false,
            team: false,
            marked: false,
            source: transfer.source,
        }));
    }
    arrivals.sort_by_key(|arrival| arrival.tick);
    arrivals
}

fn pick_kind(def: &FlightDef, rng: &mut Rng) -> BagKind {
    let mut pick = rng.below(def.mix.values().sum());
    let hit = |(_, share): &(&BagKind, &u32)| {
        let hit = pick < **share;
        pick = pick.wrapping_sub(**share);
        hit
    };
    def.mix.iter().find(hit).map_or(BagKind::Trolley, |(kind, _)| *kind)
}

/// All bags of an inbound plane are on the hatch within this time.
const TRANSFER_TICKS: u32 = seconds(8);

/// Share of bags a scanner sends to the second look.
pub(crate) const FLAGGED_PERCENT: u32 = 6;
