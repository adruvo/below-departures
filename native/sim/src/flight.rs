//! Flights of the day: when their chutes open and close, and when each of their bags comes down.

use serde::{Deserialize, Serialize};

use crate::bag::{BagKind, Nature};
use crate::content::Content;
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
}

#[derive(Clone, Debug)]
pub struct Flight {
    /// Flies today.
    pub active: bool,
    pub airline: String,
    pub source: u8,
    pub stand: u8,
    pub open: u32,
    pub close: u32,
    /// Bags of the day in the order they come down.
    pub arrivals: Vec<Arrival>,
    pub next: usize,
    pub loaded: u32,
    pub lost: u32,
    /// Ticks its delivered bags spent below, summed.
    pub travel: u64,
}

/// What a save keeps of a flight; the arrivals come from the seed.
#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct FlightState {
    pub stand: u8,
    pub next: usize,
    pub loaded: u32,
    pub lost: u32,
    pub travel: u64,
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

impl Flights {
    pub fn new(content: &Content) -> Self {
        let list = content
            .airport
            .flights
            .iter()
            .map(|def| Flight {
                active: false,
                airline: def.airline.clone(),
                source: def.source,
                stand: def.stand,
                open: seconds(def.open),
                close: seconds(def.close),
                arrivals: Vec::new(),
                next: 0,
                loaded: 0,
                lost: 0,
                travel: 0,
            })
            .collect();
        Self { list, now: 0 }
    }

    /// Fills the day of flight `id`. The same seed and day give the same bags.
    pub fn schedule(&mut self, content: &Content, id: u8, seed: u64, day: u32) {
        let def = &content.airport.flights[id as usize];
        let flight = &mut self.list[id as usize];
        flight.active = true;
        flight.open = seconds(def.open);
        flight.close = seconds(def.close);
        flight.arrivals = arrivals(content, id, seed, day);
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

    pub fn is_early(&self, id: u8) -> bool {
        let flight = self.get(id);
        flight.active && self.now < flight.open
    }

    pub fn is_late(&self, id: u8) -> bool {
        let flight = self.get(id);
        !flight.active || self.now >= flight.close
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

    /// Whether `id` could load at `stand` without meeting another flight there.
    pub fn fits(&self, id: u8, stand: u8) -> bool {
        let flight = self.get(id);
        self.list.iter().enumerate().all(|(other_id, other)| {
            other_id == id as usize
                || !other.active
                || other.stand != stand
                || other.close <= flight.open
                || flight.close <= other.open
        })
    }
}

/// Bags come in a hump: few at first, most in the middle, some at the last minute.
fn arrivals(content: &Content, id: u8, seed: u64, day: u32) -> Vec<Arrival> {
    let def = &content.airport.flights[id as usize];
    let security = content.airport.security;
    let mut rng = Rng::stream(seed, &[1, u64::from(day), u64::from(id)]);
    let (first, last) = (seconds(def.checkin.0), seconds(def.checkin.1));
    let total: u32 = def.mix.values().sum();
    let mut arrivals: Vec<Arrival> = (0..def.bags)
        .map(|_| {
            let span = last - first;
            let tick = first + (rng.below(span) + rng.below(span)) / 2;
            let mut pick = rng.below(total);
            let kind = def
                .mix
                .iter()
                .find(|(_, share)| {
                    let hit = pick < **share;
                    pick = pick.wrapping_sub(**share);
                    hit
                })
                .map_or(BagKind::Trolley, |(kind, _)| *kind);
            let nature = content.bag(kind).nature;
            Arrival {
                tick,
                kind,
                priority: rng.percent(def.priority),
                flagged: security && (rng.percent(FLAGGED_PERCENT) || nature == Nature::Sealed),
                team: false,
            }
        })
        .collect();
    arrivals.sort_by_key(|arrival| arrival.tick);
    arrivals
}

/// Share of bags a scanner sends to the second look.
pub(crate) const FLAGGED_PERCENT: u32 = 6;
