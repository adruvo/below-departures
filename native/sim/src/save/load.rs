//! From a save to an airport. Every bag gets its place back, or the save is refused.

use std::collections::BTreeMap;
use std::sync::Arc;

use serde::Deserialize;

use crate::bag::{Bag, BagId, Bags};
use crate::content::Content;
use crate::flight::FlightState;
use crate::grid::Cell;
use crate::layout::Layout;
use crate::save::{LoadError, Save, SavedLine, SavedPart, VERSION, old};
use crate::world::World;

impl Save {
    /// Reads a text of this version or an older one.
    pub fn read(content: &Content, text: &str) -> Result<Self, LoadError> {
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
        if content.airport.id != header.airport {
            return Err(LoadError::WrongAirport);
        }
        if header.version < VERSION {
            return old::read(content, header.version, text).map_err(unreadable);
        }
        serde_json::from_str(text).map_err(unreadable)
    }
}

impl World {
    pub fn from_json(content: Arc<Content>, text: &str) -> Result<Self, LoadError> {
        let save = Save::read(&content, text)?;
        Self::load(content, save)
    }

    /// Opens an airport exactly as it was saved, with the content it was saved with.
    pub(super) fn build(base: Arc<Content>, mut save: Save) -> Result<Self, LoadError> {
        let content = save.books.content_of(&base);
        save.check(&content)?;
        let mut world = Self::bare(content, save.seed);
        world.base = base;
        world.clock = save.clock;
        world.time = save.time;
        world.books = save.books;
        world.books.forget_unknown(&world.content);
        world.log = save.log;
        world.incidents = save.incidents;
        world.effects = save.effects;
        world.fuse = save.fuse;
        world.wishes = save.wishes;
        world.wishes.forget_unknown(&world.content);
        world.take_ground(&save.land);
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
        world.heat.cells = by_index(&world.layout, save.heat);
        world.heat.passes = by_index(&world.layout, save.passes);
        world.audit().map_err(LoadError::Uncounted)?;
        Ok(world)
    }

    /// Land that was bought, and what building works changed about the floor.
    pub(crate) fn take_ground(&mut self, land: &BTreeMap<String, u32>) {
        for (id, parcel) in self.content.airport.parcels.iter().enumerate() {
            if land.contains_key(&parcel.id) {
                self.layout.own_parcel(id);
            }
        }
        self.alter_building();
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
                        .all(|cell| self.layout.is_ground(cell) && self.layout.at(cell).is_none());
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

    pub(super) fn load_flights(&mut self, now: u32, saved: &BTreeMap<String, FlightState>) {
        for signed in self.books.signed.clone() {
            self.schedule(&signed.contract);
        }
        for guest in self.content.airport.guests.clone() {
            self.schedule_flight(&guest);
        }
        self.stand_in_line();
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

/// Counts of single cells as a list over all of them.
fn by_index(layout: &Layout, counts: Vec<(Cell, u32)>) -> Vec<u32> {
    let mut all = vec![0; layout.cell_count()];
    for (cell, count) in counts {
        if let Some(index) = layout.index(cell) {
            all[index] = count;
        }
    }
    all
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
