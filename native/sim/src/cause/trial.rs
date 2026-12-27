//! The day that has just ended, once more, with something changed: what an advice is tried with before
//! anybody hears it.

use std::collections::BTreeSet;
use std::sync::Arc;

use super::Verdict;
use super::state::FAR;
use crate::command::Command;
use crate::flight::Arrival;
use crate::grid::Cell;
use crate::line::{LineId, NO_LINE};
use crate::part::{Config, PartId, PartKind, PartSpec};
use crate::shape::{BeltShape, belt_shape};
use crate::units::seconds;
use crate::world::{Time, World};

/// Money for whatever is tried. Nobody pays for a thought.
const PURSE: u32 = 1_000_000_000;

/// Things that cannot be built, to find out what holds the bags up.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub(crate) struct Ease {
    /// Scanners and second looks take half the time, as two side by side would.
    pub scanners: bool,
}

impl Ease {
    /// Two machines side by side take half the time.
    pub const fn at_scanners(self, ticks: u32) -> u32 {
        if self.scanners { ticks / 2 } else { ticks }
    }
}

/// A day to try things on.
pub(super) struct Trial {
    /// The evening before it, with the hall as it stands now.
    pub(super) eve: World,
    /// Bags that got to their plane, all of them and those of the flights in question.
    pub(super) usual: Outcome,
    pub(super) flights: Vec<u8>,
}

#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub(super) struct Outcome {
    pub(super) all: u32,
    pub(super) theirs: u32,
}

impl Trial {
    /// `None` when nobody remembers the morning, as after loading.
    pub(super) fn of(world: &World, flights: &[u8]) -> Option<Self> {
        let mut eve = (**world.morning.as_ref()?).clone();
        // Parts and belts know each other by number.
        eve.layout = world.layout.clone();
        eve.network = world.network.clone();
        eve.assemble_all();
        eve.books.money = PURSE;
        // Gates that were changed in the course of the day.
        let of_day = world.log.iter().filter(|order| order.clock < world.clock);
        for order in of_day.filter(|order| matches!(order.command, Command::MoveFlight { .. })) {
            // One that cannot be moved any more flies from where it stood.
            let _ = eve.apply(order.command.clone());
        }
        eve.know();
        let usual = run(eve.clone(), flights)?;
        Some(Self { eve, usual, flights: flights.to_vec() })
    }

    /// The same day with other parts.
    pub(super) fn with(&self, place: &[PartSpec], ease: Ease) -> Option<Outcome> {
        let mut world = self.eve.clone();
        if !place.is_empty() {
            let order = Command::Edit { remove: Vec::new(), place: place.to_vec() };
            world.apply(order).ok()?;
        }
        world.ease = ease;
        run(world, &self.flights)
    }

    /// The same day when only these flights use the hall.
    pub(super) fn alone(&self) -> Option<Outcome> {
        let mut world = self.eve.clone();
        for (id, flight) in world.flights.list.iter_mut().enumerate() {
            if !self.flights.contains(&(id as u8)) {
                flight.cancel();
            }
        }
        run(world, &self.flights)
    }

    pub(super) fn cost(&self, place: &[PartSpec]) -> i64 {
        self.eve.check_edit(&[], place).map_or(0, |plan| plan.cost)
    }
}

/// Plays a day without anybody at the airport. `None` when it cannot begin.
fn run(mut world: World, flights: &[u8]) -> Option<Outcome> {
    world.apply(Command::OpenDay).ok()?;
    let limit = world.clock + world.content.day_ticks() + seconds(120);
    let mut loaded = Outcome::default();
    while world.time == Time::Day && world.clock < limit {
        world.step();
        world.events.clear();
        world.motions.clear();
        if world.time == Time::Day {
            let all = world.flights.active().map(|(id, flight)| (id, flight.loaded));
            loaded = Outcome::default();
            for (id, bags) in all {
                loaded.all += bags;
                loaded.theirs += if flights.contains(&id) { bags } else { 0 };
            }
        }
    }
    Some(loaded)
}

impl World {
    /// Keeps the evening for [`Trial`].
    pub(crate) fn keep_morning(&mut self) {
        self.morning = None;
        self.morning = Some(Arc::new(self.clone()));
    }

    /// Every part on the ways of these flights, in the order the bags come by.
    pub(super) fn parts_on_way(&self, why: &Verdict) -> Vec<PartId> {
        let mut found = Vec::new();
        for id in &why.flights {
            let Some(way) = self.way_of(*id) else { continue };
            for hall in 0..self.queues.len() {
                let uses = |bag: &Arrival| usize::from(bag.source) == hall;
                let start = self.source_line(hall);
                let is_used = self.flights.get(*id).arrivals.iter().any(uses);
                if !is_used || start == NO_LINE || way.ticks[start as usize] == FAR {
                    continue;
                }
                let mut spot = start as usize;
                // A shortest way comes to no place twice.
                for _ in 0..way.next.len() {
                    if let Some(line) = self.network.get(spot as LineId) {
                        found.extend(line.lanes.iter().map(|lane| lane.part));
                    }
                    if way.next[spot] == spot {
                        break;
                    }
                    spot = way.next[spot];
                }
            }
        }
        let mut seen = BTreeSet::new();
        found.retain(|part| seen.insert(*part));
        found
    }

    /// Bends of express belts on this way: one long bag slows all of them down to a plain belt.
    pub(super) fn bends_on(&self, way: &[PartId]) -> Vec<Cell> {
        let specs = way.iter().map(|id| &self.layout.part(*id).spec);
        let bends = specs.filter(|spec| spec.kind == PartKind::ExpressBelt && self.is_bend(spec));
        bends.map(|spec| spec.cell).collect()
    }

    /// The same way with every belt as `kind` says for a bend and for the rest.
    pub(super) fn belts_like(
        &self,
        way: &[PartId],
        bend: PartKind,
        straight: PartKind,
    ) -> Vec<PartSpec> {
        let belts = way.iter().map(|id| &self.layout.part(*id).spec);
        let belts = belts.filter(|spec| spec.kind.is_belt()).map(|spec| {
            let kind = if self.is_bend(spec) { bend } else { straight };
            (spec.kind != kind).then(|| PartSpec::new(kind, spec.cell, spec.dir))
        });
        belts.flatten().collect()
    }

    fn is_bend(&self, spec: &PartSpec) -> bool {
        matches!(belt_shape(&self.layout, spec), BeltShape::CurveLeft | BeltShape::CurveRight)
    }

    /// Stores wherever the way goes straight on for long enough, with a tag reader before them where
    /// nobody reads. `is_own` leaves out what lies before the last fork: others need that belt.
    pub(super) fn more_room(&self, way: &[PartId], is_own: bool) -> Vec<PartSpec> {
        let length = PartKind::Store.size().0 as usize;
        let specs: Vec<&PartSpec> = way.iter().map(|id| &self.layout.part(*id).spec).collect();
        let is_plain = |spec: &&PartSpec| {
            spec.kind.is_belt() && belt_shape(&self.layout, spec) == BeltShape::Straight
        };
        let reads = |spec: &&PartSpec| {
            matches!(spec.kind, PartKind::Reader | PartKind::Scanner | PartKind::BigScanner)
        };
        let fork = specs.iter().rposition(|spec| spec.kind.has_rule()).filter(|_| is_own);
        let own = fork.map_or(0, |at| at + 1);
        let mut place = Vec::new();
        let mut at = match specs.iter().position(reads) {
            Some(reader) => own.max(reader + 1),
            None => {
                let first = specs.iter().skip(own).position(is_plain).map(|first| first + own);
                let Some(first) = first else { return place };
                place.push(PartSpec::new(PartKind::Reader, specs[first].cell, specs[first].dir));
                first + 1
            }
        };
        let readers = place.len();
        while at + length <= specs.len() {
            let run = &specs[at..at + length];
            let goes_on = run.windows(2).all(|pair| {
                pair[1].dir == pair[0].dir && pair[1].cell == pair[0].cell.step(pair[0].dir)
            });
            if goes_on && run.iter().all(is_plain) {
                place.push(PartSpec::new(PartKind::Store, run[0].cell, run[0].dir));
                at += length;
            } else {
                at += 1;
            }
        }
        if place.len() == readers { Vec::new() } else { place }
    }

    /// Stores and towers on the way that let their bags go so many seconds before the gate opens.
    pub(super) fn sooner(&self, way: &[PartId], lead: u32) -> Vec<PartSpec> {
        let specs = way.iter().map(|id| &self.layout.part(*id).spec);
        let late = specs.filter(|spec| spec.kind.is_store() && spec.lead() < lead);
        late.map(|spec| {
            let config = match spec.config {
                Config::Order { order, .. } => Config::Order { lead, order },
                _ => Config::Lead(lead),
            };
            PartSpec { config, ..spec.clone() }
        })
        .collect()
    }
}
