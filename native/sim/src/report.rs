//! The page the player reads at night.

use std::collections::{BTreeMap, BTreeSet};

use serde::{Deserialize, Serialize};

use crate::bag::BagKind;
use crate::cause::{Advice, Damage};
use crate::event::Loss;
use crate::flight::Flights;
use crate::grid::Cell;
use crate::incident::End;
use crate::tip::Tip;
use crate::wish::WishReport;

/// Counts of the running day.
#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize, Default)]
pub struct Tally {
    pub delivered: u32,
    pub losses: BTreeMap<Loss, u32>,
    pub income: u32,
    pub fines: u32,
    /// Energy in units of one tick.
    pub energy: u64,
    /// Tick of the day when the last bag was in its plane.
    #[serde(default)]
    pub last: u32,
    /// Kinds that need care and came down today.
    #[serde(default)]
    pub special: BTreeSet<BagKind>,
    #[serde(default)]
    pub damages: Vec<Damage>,
    /// When the player last changed the hall today.
    #[serde(default)]
    pub changed: Option<u32>,
    /// Bags the second look has opened.
    #[serde(default)]
    pub opened: u32,
    #[serde(default)]
    pub ribbons: Vec<Ribbon>,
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
    /// Not there when the airline has no wish.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub wish: Option<WishReport>,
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
    /// See [`Tally::last`].
    #[serde(default)]
    pub last: u32,
    /// Bronze 1, silver 2, gold 3 for on time, compact and energy.
    pub medals: [u8; 3],
    /// The same for the values of the day, whether the goal was reached or not.
    #[serde(default)]
    pub levels: [u8; 3],
    pub goal_reached: bool,
    /// The goal was reached for the first time on this day.
    #[serde(default)]
    pub goal_is_new: bool,
    /// Every cause of a lost bag with its place, the dearest first.
    #[serde(default)]
    pub damages: Vec<Damage>,
    /// The one thing worth improving, see [`Tip`].
    #[serde(default)]
    pub tip: Option<Tip>,
    /// What was tried and helps, once somebody has tried it. See [`World::seek_advice`].
    ///
    /// [`World::seek_advice`]: crate::world::World::seek_advice
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub advice: Option<Advice>,
    /// Bags the second look has opened.
    #[serde(default)]
    pub opened: u32,
    /// Bags with a ribbon and where they ended.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub ribbons: Vec<Ribbon>,
    /// What came to light on this day, see [`crate::keepsake`].
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub found: Vec<String>,
}

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Ribbon {
    /// The incident that brought it.
    pub by: String,
    pub end: End,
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
