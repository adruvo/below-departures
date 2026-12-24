//! Saves. The plan, the books and every bag with its place; lines are rebuilt on loading and
//! come out the same, because they depend on the plan alone.

use std::collections::BTreeMap;
use std::convert::Infallible;
use std::fmt;
use std::sync::Arc;

use serde::{Deserialize, Serialize};

use crate::bag::{Bag, BagId, Bags};
use crate::campaign::Books;
use crate::cause::Holdups;
use crate::content::Content;
use crate::flight::FlightState;
use crate::fuse::Fuse;
use crate::grid::Cell;
use crate::node::NodeState;
use crate::old_save;
use crate::part::{PartSpec, Slot};
use crate::replay::Logged;
use crate::trouble::{Failing, Trouble};
use crate::wish::Wishes;
use crate::world::{Time, World};

/// Bump when the shape of [`Save`] or the floor of an airport changes, and teach
/// [`crate::old_save`] what came before.
pub const VERSION: u32 = 4;

/// Airports with another floor since version 4.
const REDRAWN: [&str; 3] = ["fogmoor", "dune_gate", "meridian"];

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct Save {
    pub version: u32,
    pub airport: String,
    pub seed: u64,
    pub clock: u32,
    pub now: u32,
    pub time: Time,
    pub books: Books,
    pub parcels: Vec<bool>,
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
    /// Cell index and samples.
    pub heat: Vec<(usize, u32)>,
    /// Cell index and bags that came onto the line that starts there.
    #[serde(default)]
    pub passes: Vec<(usize, u32)>,
    #[serde(default)]
    pub trouble: Option<Trouble>,
    #[serde(default)]
    pub failing: Option<Failing>,
    #[serde(default)]
    pub fuse: Fuse,
    /// Not there when no airline of the day has any.
    #[serde(default, skip_serializing_if = "Wishes::is_empty")]
    pub wishes: Wishes,
    pub log: Vec<Logged>,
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
        Save {
            version: VERSION,
            airport: self.content.airport.id.clone(),
            seed: self.seed,
            clock: self.clock,
            now: self.flights.now,
            time: self.time,
            books: self.books.clone(),
            parcels: self.layout.owned_parcels().to_vec(),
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
            flights: self
                .flights
                .list
                .iter()
                .zip(&self.content.airport.flights)
                .map(|(flight, def)| {
                    let state = FlightState {
                        stand: flight.stand,
                        next: flight.next,
                        loaded: flight.loaded,
                        lost: flight.lost,
                        travel: flight.travel,
                        berth: flight.berth,
                    };
                    (def.code.clone(), state)
                })
                .collect(),
            heat: counted(&self.heat.cells),
            passes: counted(&self.heat.passes),
            trouble: self.trouble,
            failing: self.failing,
            fuse: self.fuse,
            wishes: self.wishes.clone(),
            log: self.log.clone(),
        }
    }

    pub fn to_json(&self) -> String {
        serde_json::to_string(&self.save()).expect("saves hold plain data")
    }

    pub fn from_json(content: Arc<Content>, text: &str) -> Result<Self, LoadError> {
        #[derive(Deserialize)]
        struct Header {
            version: u32,
            airport: String,
        }
        let unreadable = |error: serde_json::Error| LoadError::Unreadable(error.to_string());
        let header: Header = serde_json::from_str(text).map_err(unreadable)?;
        if header.version > VERSION {
            return Err(LoadError::TooNew(header.version));
        }
        // Versions 2 and 3 only lack what did not exist yet, unless the floor is another one now.
        let is_redrawn = header.version < 4 && REDRAWN.contains(&header.airport.as_str());
        if header.version < 2 || is_redrawn {
            return old_save::load(content, serde_json::from_str(text).map_err(unreadable)?);
        }
        Self::load(content, serde_json::from_str(text).map_err(unreadable)?)
    }

    pub fn load(content: Arc<Content>, save: Save) -> Result<Self, LoadError> {
        if content.airport.id != save.airport {
            return Err(LoadError::WrongAirport);
        }
        save.check(&content)?;
        let mut world = Self::bare(content, save.seed);
        world.clock = save.clock;
        world.time = save.time;
        world.books = save.books;
        world.books.forget_unknown(&world.content);
        world.log = save.log;
        world.trouble = save.trouble;
        world.failing = save.failing;
        world.fuse = save.fuse;
        world.wishes = save.wishes;
        world.wishes.forget_unknown(&world.content);
        for (id, owned) in save.parcels.iter().enumerate() {
            if *owned {
                world.layout.own_parcel(id);
            }
        }
        world.alter_building();
        world.load_parts(save.parts)?;
        world.assemble_all();
        world.load_flights(save.now, &save.flights);
        world.bags = Bags::with_next_serial(save.next_serial);
        let mut places = Places::new(save.bags, &mut world.bags);
        for id in world.layout.sorted_ids() {
            world.layout.part_mut(id).node.renumber(|bag| places.take(bag))?;
        }
        world.load_lines(save.lines, &mut places)?;
        for (cell, bag) in save.trays {
            let bag = places.take(bag)?;
            let tray = world.network.rings.iter_mut().find_map(|ring| {
                let tile = ring.tiles.iter().position(|tile| tile.cell == cell)?;
                ring.trays.get_mut(tile)
            });
            *tray.ok_or(LoadError::Damaged("trays"))? = Some(bag);
        }
        for (queue, saved) in world.queues.iter_mut().zip(save.queues) {
            for bag in saved {
                queue.push_back(places.take(bag)?);
            }
        }
        world.holdups = save.holdups;
        if !places.is_done() {
            return Err(LoadError::Damaged("bags without a place"));
        }
        for (index, samples) in save.heat {
            *world.heat.cells.get_mut(index).ok_or(LoadError::Damaged("heat"))? = samples;
        }
        for (index, bags) in save.passes {
            *world.heat.passes.get_mut(index).ok_or(LoadError::Damaged("passes"))? = bags;
        }
        world.audit().map_err(LoadError::Uncounted)?;
        Ok(world)
    }

    /// Places the parts. Bags inside of them still have their numbers from the save.
    fn load_parts(&mut self, parts: Vec<SavedPart>) -> Result<(), LoadError> {
        for SavedPart { spec, node } in parts {
            if !spec.kind.keeps_bags() && node.inside().next().is_some() {
                return Err(LoadError::Damaged("bags inside a part that takes none"));
            }
            let id = match self.layout.at(spec.cell) {
                Some(id) if self.layout.part(id).spec == spec => id,
                Some(_) => return Err(LoadError::Damaged("parts overlap")),
                None if spec.kind.is_fixed() => {
                    return Err(LoadError::Damaged("openings"));
                }
                None => {
                    let free = spec
                        .cells()
                        .all(|cell| self.layout.is_usable(cell) && self.layout.at(cell).is_none());
                    if !free {
                        return Err(LoadError::Damaged("parts overlap"));
                    }
                    self.layout.place(spec)
                }
            };
            self.layout.part_mut(id).node = node;
        }
        Ok(())
    }

    fn load_flights(&mut self, now: u32, saved: &BTreeMap<String, FlightState>) {
        for signed in self.books.signed.clone() {
            self.schedule(&signed.contract);
        }
        self.flights.now = now;
        let content = Arc::clone(&self.content);
        for (flight, def) in self.flights.list.iter_mut().zip(&content.airport.flights) {
            if let Some(state) = saved.get(&def.code) {
                flight.stand = state.stand;
                flight.next = state.next.min(flight.arrivals.len());
                flight.loaded = state.loaded;
                flight.lost = state.lost;
                flight.travel = state.travel;
                flight.berth = state.berth;
            }
        }
    }

    fn load_lines(&mut self, lines: Vec<SavedLine>, places: &mut Places) -> Result<(), LoadError> {
        for saved in lines {
            let id = self
                .layout
                .part_at(saved.start)
                .and_then(|part| part.lines.get(saved.slot).copied())
                .filter(|id| {
                    self.network
                        .get(*id)
                        .is_some_and(|line| line.key() == (saved.start, saved.slot))
                })
                .ok_or(LoadError::Damaged("lines"))?;
            for (bag, front) in saved.bags {
                let bag = places.take(bag)?;
                let details = self.bags.get(bag);
                let nature = self.content.bag(details.kind).nature;
                self.network.line_mut(id).push(bag, details.length, front, nature);
            }
            self.network.line_mut(id).moving = saved.moving;
        }
        Ok(())
    }
}

/// The values that are not 0, with their index.
fn counted(values: &[u32]) -> Vec<(usize, u32)> {
    values.iter().copied().enumerate().filter(|(_, value)| *value > 0).collect()
}

/// Hands out each saved bag exactly once.
struct Places {
    ids: Vec<Option<BagId>>,
}

impl Places {
    fn new(saved: Vec<Bag>, bags: &mut Bags) -> Self {
        Self { ids: saved.into_iter().map(|bag| Some(bags.insert(bag))).collect() }
    }

    fn take(&mut self, index: u32) -> Result<BagId, LoadError> {
        self.ids
            .get_mut(index as usize)
            .and_then(Option::take)
            .ok_or(LoadError::Damaged("a bag is in two places"))
    }

    fn is_done(&self) -> bool {
        self.ids.iter().all(Option::is_none)
    }
}
