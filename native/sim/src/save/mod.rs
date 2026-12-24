//! Saves. The plan, the books and every bag with its place; lines are rebuilt on loading and
//! come out the same, because they depend on the plan alone.
//!
//! A save knows the names its numbers stood for and the revision of the content it was made with.
//! When the airport is another one now, [`settle`] gives the numbers new places and pays back what has
//! none.

mod check;
mod load;
pub(crate) mod old;
mod settle;

use std::collections::BTreeMap;
use std::convert::Infallible;
use std::fmt;

use serde::{Deserialize, Serialize};

use crate::bag::{Bag, BagId};
use crate::books::Books;
use crate::cause::Holdups;
use crate::content::Names;
use crate::flight::{Flight, FlightState};
use crate::fuse::Fuse;
use crate::grid::Cell;
use crate::incident::{Active, Incident};
use crate::node::NodeState;
use crate::part::{PartSpec, Slot};
use crate::replay::Logged;
use crate::wish::Wishes;
use crate::world::{Time, World};

pub use settle::Settled;

/// Bump when the shape of [`Save`] changes, and teach [`old`] what came before. Changes of the
/// content need nothing.
pub const VERSION: u32 = 7;

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct Save {
    pub version: u32,
    pub airport: String,
    /// See [`crate::content::Content::revision`].
    pub revision: u32,
    /// What the numbers in here stand for.
    pub names: Names,
    /// See [`crate::scenario::Play`].
    pub scenario: String,
    pub deal: u64,
    pub seed: u64,
    pub clock: u32,
    pub now: u32,
    pub time: Time,
    pub books: Books,
    /// Names of the land and the works that were paid for, with their price. It comes back when a
    /// later version of the game has them no more.
    pub land: BTreeMap<String, u32>,
    pub works: BTreeMap<String, u32>,
    pub parts: Vec<SavedPart>,
    pub bags: Vec<Bag>,
    pub next_serial: u32,
    /// All lines with bags or a stopped belt.
    pub lines: Vec<SavedLine>,
    pub trays: Vec<(Cell, u32)>,
    pub queues: Vec<Vec<u32>>,
    /// Not in older saves, and not when nobody waits.
    #[serde(default, skip_serializing_if = "Holdups::is_none")]
    pub holdups: Holdups,
    /// By flight code, so new flights in a later version do not mix them up.
    pub flights: BTreeMap<String, FlightState>,
    /// Samples per cell.
    pub heat: Vec<(Cell, u32)>,
    /// Bags that came onto the line that starts at a cell.
    #[serde(default)]
    pub passes: Vec<(Cell, u32)>,
    #[serde(default)]
    pub incidents: Vec<Incident>,
    #[serde(default)]
    pub effects: Vec<Active>,
    #[serde(default)]
    pub fuse: Fuse,
    /// Not there when no airline of the day has any.
    #[serde(default, skip_serializing_if = "Wishes::is_empty")]
    pub wishes: Wishes,
    pub log: Vec<Logged>,
    /// What a version before this one could not take over.
    #[serde(skip)]
    pub settled: Settled,
}

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct SavedPart {
    #[serde(flatten)]
    pub spec: PartSpec,
    #[serde(default, skip_serializing_if = "NodeState::is_fresh")]
    pub node: NodeState,
}

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct SavedLine {
    pub start: Cell,
    pub slot: Slot,
    pub moving: bool,
    /// Index into the bags of the save and position of the front, first bag first.
    pub bags: Vec<(u32, i32)>,
}

#[derive(Clone, Debug, PartialEq, Eq)]
pub enum LoadError {
    /// Written by a newer game.
    TooNew(u32),
    WrongAirport,
    /// The schedule of a day from before an update: it is another day now.
    Outdated,
    /// The file contradicts itself or the game data.
    Damaged(&'static str),
    /// It could be built, but a bag is doubled, lost or inside another one.
    Uncounted(String),
    Unreadable(String),
}

impl fmt::Display for LoadError {
    /// One word for the game, and in brackets what a report needs.
    fn fmt(&self, out: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            LoadError::TooNew(version) => write!(out, "too_new (version {version})"),
            LoadError::WrongAirport => write!(out, "wrong_airport"),
            LoadError::Outdated => write!(out, "outdated"),
            LoadError::Damaged(what) => write!(out, "damaged ({what})"),
            LoadError::Uncounted(what) => write!(out, "damaged ({what})"),
            LoadError::Unreadable(what) => write!(out, "unreadable ({what})"),
        }
    }
}

impl World {
    pub fn save(&self) -> Save {
        // By serial: ids depend on which bags left before, serials do not.
        let mut ids: Vec<BagId> = self.bags.ids().collect();
        ids.sort_unstable_by_key(|id| self.bags.get(*id).serial);
        let index: BTreeMap<BagId, u32> =
            ids.iter().enumerate().map(|(index, id)| (*id, index as u32)).collect();
        let mut lines: Vec<SavedLine> = self
            .network
            .iter()
            .filter(|(_, line)| line.head().is_some() || !line.moving)
            .map(|(_, line)| SavedLine {
                start: line.key().0,
                slot: line.key().1,
                moving: line.moving,
                bags: line.fronts().map(|(item, front)| (index[&item.bag], front)).collect(),
            })
            .collect();
        lines.sort_by_key(|line| (line.start, line.slot));
        let part = |id| {
            let part = self.layout.part(id);
            let mut node = part.node.clone();
            let Ok(()) = node.renumber(|bag| Ok::<_, Infallible>(index[&bag]));
            SavedPart { spec: part.spec.clone(), node }
        };
        let airport = &self.content.airport;
        let bought = airport.parcels.iter().enumerate();
        let bought = bought.filter(|(id, parcel)| parcel.cost > 0 && self.layout.owns_parcel(*id));
        let built = self.books.works.iter().filter_map(|id| self.content.work(id));
        Save {
            version: VERSION,
            airport: airport.id.clone(),
            revision: self.content.revision(),
            names: Names::of(airport),
            scenario: self.content.play.scenario.clone(),
            deal: self.content.play.deal,
            seed: self.seed,
            clock: self.clock,
            now: self.flights.now,
            time: self.time,
            books: self.books.clone(),
            land: bought.map(|(_, parcel)| (parcel.id.clone(), parcel.cost)).collect(),
            works: built.map(|work| (work.id.clone(), work.cost)).collect(),
            parts: self.layout.sorted_ids().into_iter().map(part).collect(),
            bags: ids.iter().map(|id| self.bags.get(*id).clone()).collect(),
            next_serial: self.bags.next_serial(),
            lines,
            trays: crate::ring::trays_by_cell(&self.network.rings)
                .into_iter()
                .map(|(cell, bag)| (cell, index[&bag]))
                .collect(),
            queues: self
                .queues
                .iter()
                .map(|queue| queue.iter().map(|id| index[id]).collect())
                .collect(),
            holdups: self.holdups.clone(),
            flights: self.flight_states(),
            heat: self.counted(&self.heat.cells),
            passes: self.counted(&self.heat.passes),
            incidents: self.incidents.clone(),
            effects: self.effects.clone(),
            fuse: self.fuse,
            wishes: self.wishes.clone(),
            log: self.log.clone(),
            settled: Settled::default(),
        }
    }

    pub fn to_json(&self) -> String {
        serde_json::to_string(&self.save()).expect("saves hold plain data")
    }

    /// What of the flights the plan of their day does not say.
    fn flight_states(&self) -> BTreeMap<String, FlightState> {
        let flights = self.flights.list.iter().zip(&self.content.airport.flights);
        let state = |flight: &Flight| FlightState {
            stand: flight.stand,
            next: flight.next,
            loaded: flight.loaded,
            lost: flight.lost,
            travel: flight.travel,
            berth: flight.berth,
        };
        flights.map(|(flight, def)| (def.code.clone(), state(flight))).collect()
    }

    /// In the middle of a day whose plan has changed. Bags that came down already are not touched by
    /// that, so every flight goes on where it is.
    pub(crate) fn plan_flights_again(&mut self) {
        let states = self.flight_states();
        self.load_flights(self.flights.now, &states);
    }

    /// The values of a list over all cells that are not 0.
    fn counted(&self, values: &[u32]) -> Vec<(Cell, u32)> {
        let counts = values.iter().enumerate().filter(|(_, value)| **value > 0);
        counts.map(|(index, value)| (self.layout.cell_at(index), *value)).collect()
    }
}

/// A list over all halls, in the order of their new numbers.
pub(crate) fn by_number<T: Default + Clone>(
    list: Vec<T>,
    numbers: &[Option<u8>],
    count: usize,
) -> Vec<T> {
    let mut moved = vec![T::default(); count];
    for (one, number) in list.into_iter().zip(numbers) {
        if let Some(place) = number.and_then(|number| moved.get_mut(usize::from(number))) {
            *place = one;
        }
    }
    moved
}
