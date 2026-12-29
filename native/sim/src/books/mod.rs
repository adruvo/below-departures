//! What is kept between two days: money, contracts, stamps and what they unlock, and what the airport
//! remembers. Each has a file of its own; the evening that touches all of them is in [`day`].

use std::collections::BTreeSet;

use serde::{Deserialize, Serialize};

use crate::content::Content;
use crate::evening::diary::Diary;
use crate::part::PartKind;
use crate::report::{Report, Tally};
use crate::upstairs::Stall;

mod contracts;
mod day;
pub mod endless;
mod gifts;
mod medals;
mod memory;
mod till;
mod unlocks;
pub mod works;

pub use contracts::{PATIENCE, Signed, pleased};
pub use endless::Endless;
pub use gifts::{GIFTS, Gift};
pub use memory::Memory;

/// Contracts and unlocks are offered in threes.
pub const OFFERS: usize = 3;

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct Books {
    /// The day that runs or comes next, from 1.
    pub day: u32,
    pub money: u32,
    pub stamps: u32,
    pub parts: BTreeSet<PartKind>,
    /// Unlock groups that were taken.
    pub groups: Vec<usize>,
    pub signed: Vec<Signed>,
    /// Contracts of airlines that have left after they had given their stamps.
    pub stamped_before: BTreeSet<String>,
    /// Contracts whose wish was fulfilled once, see [`crate::content::ContractDef::thanks`].
    #[serde(default)]
    pub pleased: BTreeSet<String>,
    /// One contract may be signed per night.
    pub offers: Vec<String>,
    pub today: Tally,
    pub report: Option<Report>,
    pub finished: bool,
    /// Best medals so far, see [`Report::medals`].
    pub medals: [u8; 3],
    /// Building works, in the order they were paid.
    #[serde(default)]
    pub works: Vec<String>,
    /// The one that the player saves for.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub saving: Option<String>,
    /// Who stands in the hall tomorrow, nothing while nobody was chosen: see [`crate::incident::Shift`].
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub shift: Option<Vec<String>>,
    /// The colours of the house plus one, 0 for bare metal.
    #[serde(default)]
    pub livery: u8,
    /// What stands in front of the desks, see [`crate::upstairs`].
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub upstairs: Vec<Stall>,
    /// What was brought along from the airport before.
    #[serde(default)]
    pub gifts: Vec<Gift>,
    /// What was paid here for the next airport.
    #[serde(default)]
    pub packed: Vec<Gift>,
    #[serde(flatten)]
    pub endless: Endless,
    /// All bags that ever left from here in the right plane.
    #[serde(default)]
    pub carried: u32,
    /// Stamps the town gets for its help before the player gets any.
    #[serde(default)]
    pub owed: u32,
    #[serde(flatten)]
    pub memory: Memory,
    /// Only in a career that goes by a calendar, see [`crate::evening`].
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub diary: Option<Diary>,
}

impl Books {
    pub fn new(content: &Content) -> Self {
        let airport = &content.airport;
        Self {
            day: 1,
            money: airport.money,
            stamps: 0,
            parts: airport.parts.iter().copied().collect(),
            groups: Vec::new(),
            signed: airport.signed.iter().map(|id| Signed::new(id, false)).collect(),
            stamped_before: BTreeSet::new(),
            pleased: BTreeSet::new(),
            offers: Vec::new(),
            today: Tally::default(),
            report: None,
            finished: false,
            medals: [0; 3],
            works: Vec::new(),
            saving: None,
            shift: None,
            livery: 0,
            upstairs: Vec::new(),
            gifts: Vec::new(),
            packed: Vec::new(),
            endless: Endless::default(),
            carried: 0,
            owed: 0,
            memory: Memory::default(),
            diary: None,
        }
    }
}
