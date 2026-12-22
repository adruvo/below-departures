//! The page the player reads at night.

use std::collections::{BTreeMap, BTreeSet};

use serde::{Deserialize, Serialize};

use crate::bag::BagKind;
use crate::content::{Content, Medals};
use crate::event::Loss;
use crate::flight::Flights;
use crate::grid::Cell;
use crate::tip::Tip;

/// Counts of the running day.
#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize, Default)]
pub struct Tally {
    pub delivered: u32,
    pub losses: BTreeMap<Loss, u32>,
    pub income: u32,
    pub fines: u32,
    /// Energy in units of one tick.
    pub energy: u64,
    /// Kinds that need care and came down today.
    #[serde(default)]
    pub special: BTreeSet<BagKind>,
    #[serde(default)]
    pub places: Vec<LossPlace>,
    /// Bags that came too late or not at all, by the rack or tower that had kept them until the gate was open.
    #[serde(default)]
    pub kept: Vec<(Cell, u32)>,
}

/// Bags that were lost for one reason in one place.
#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct LossPlace {
    pub reason: Loss,
    pub cell: Cell,
    pub bags: u32,
}

impl Tally {
    pub fn lost_at(&mut self, reason: Loss, cell: Cell) {
        let known = |place: &&mut LossPlace| (place.reason, place.cell) == (reason, cell);
        match self.places.iter_mut().find(known) {
            Some(place) => place.bags += 1,
            None => self.places.push(LossPlace { reason, cell, bags: 1 }),
        }
    }

    pub fn kept_by(&mut self, store: Cell) {
        match self.kept.iter_mut().find(|(cell, _)| *cell == store) {
            Some((_, bags)) => *bags += 1,
            None => self.kept.push((store, 1)),
        }
    }
}

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct FlightReport {
    pub flight: u8,
    pub planned: u32,
    pub loaded: u32,
    /// Average seconds its bags spent below.
    pub seconds: u32,
}

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct ContractReport {
    pub contract: String,
    pub percent: u32,
    pub target: u32,
    pub met: bool,
    pub reward: u32,
    pub stamps: u32,
    /// Days below the target until the airline leaves.
    pub days_left: u8,
}

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct Report {
    pub day: u32,
    pub planned: u32,
    pub delivered: u32,
    pub losses: BTreeMap<Loss, u32>,
    pub income: u32,
    pub fines: u32,
    pub rewards: u32,
    pub flights: Vec<FlightReport>,
    pub contracts: Vec<ContractReport>,
    /// Where bags stood longest, with the summed seconds.
    pub slowest: Option<(Cell, u32)>,
    pub on_time: u32,
    pub compact: u32,
    pub energy: u32,
    /// Bronze 1, silver 2, gold 3 for on time, compact and energy.
    pub medals: [u8; 3],
    pub goal_reached: bool,
    /// The goal was reached for the first time on this day.
    #[serde(default)]
    pub goal_is_new: bool,
    #[serde(default)]
    pub places: Vec<LossPlace>,
    /// See [`Tally::kept`].
    #[serde(default)]
    pub kept: Vec<(Cell, u32)>,
    /// The one thing worth improving, see [`Tip`].
    #[serde(default)]
    pub tip: Option<Tip>,
}

pub fn flight_reports(flights: &Flights) -> Vec<FlightReport> {
    flights
        .active()
        .map(|(id, flight)| FlightReport {
            flight: id,
            planned: flight.arrivals.len() as u32,
            loaded: flight.loaded,
            seconds: (flight.travel / u64::from(flight.loaded.max(1))) as u32
                / crate::units::TICKS_PER_SECOND,
        })
        .collect()
}

/// Share of the bags of a contract that made it, rounded down: 89.9 is not 90.
pub fn contract_percent(content: &Content, flights: &[FlightReport], id: &str) -> u32 {
    let Some(contract) = content.contract(id) else { return 0 };
    let mine = flights.iter().filter(|report| {
        contract.flights.contains(&content.airport.flights[report.flight as usize].code)
    });
    let (planned, loaded) = mine.fold((0, 0), |(planned, loaded), report| {
        (planned + report.planned, loaded + report.loaded)
    });
    (loaded * 100).checked_div(planned).unwrap_or(0)
}

pub fn medals(limits: &Medals, on_time: u32, compact: u32, energy: u32) -> [u8; 3] {
    let rising = |value: u32, steps: [u32; 3]| steps.iter().filter(|step| value >= **step).count();
    let falling = |value: u32, steps: [u32; 3]| steps.iter().filter(|step| value <= **step).count();
    [
        rising(on_time, limits.on_time) as u8,
        rising(compact, limits.compact) as u8,
        falling(energy, limits.energy) as u8,
    ]
}
