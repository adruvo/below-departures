//! What the coming day asks of one place, when every bag takes the shortest way to its gate: how
//! many wait there for a gate at once, and how many come by in the busiest minute. Numbers to plan
//! with, and to prove an advice with.

use serde::{Deserialize, Serialize};

use super::state::FAR;
use crate::flight::Arrival;
use crate::grid::Cell;
use crate::line::{LineEnd, LineId, NO_LINE};
use crate::node::TOWER_BAGS;
use crate::part::{OUT_FRONT, PartId, PartKind};
use crate::rates;
use crate::units::seconds;
use crate::world::World;

/// See [`World::traffic_at`].
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct Traffic {
    /// Bags that wait there for their gate at once, at the worst.
    pub waits: u32,
    /// Places for them. Stores one behind the other are one long store.
    pub room: u32,
    /// Bags that come by in the busiest minute.
    pub peak: u32,
    /// A store on the way there that keeps the bags already.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub before: Option<Cell>,
}

/// Bags of one flight from one hall on their way.
struct Stream {
    /// When they come to where the stream is now.
    ticks: Vec<u32>,
    /// Stores just passed that are one with the next one.
    row: Vec<PartId>,
    keeper: Option<PartId>,
}

/// The first and the last tick of a stay.
type Stay = (u32, u32);

impl World {
    /// `None` where nothing stands.
    pub fn traffic_at(&mut self, cell: Cell) -> Option<Traffic> {
        let target = self.layout.at(cell)?;
        self.know();
        let (mut stays, mut passes) = (Vec::new(), Vec::new());
        let mut found = Traffic { room: self.places_in(target), ..Traffic::default() };
        for (id, _) in self.flights.active() {
            for source in 0..self.queues.len() {
                self.follow_stream(id, source, target, &mut found, &mut stays, &mut passes);
            }
        }
        found.waits = most_at_once(&stays);
        found.peak = rates::busiest_minute(passes);
        // Whatever still waits here is what the other one lets by.
        found.before = found.before.filter(|_| found.waits == 0);
        Some(found)
    }

    fn follow_stream(
        &self,
        id: u8,
        source: usize,
        target: PartId,
        found: &mut Traffic,
        stays: &mut Vec<Stay>,
        passes: &mut Vec<u32>,
    ) {
        let (Some(way), start) = (self.way_of(id), self.source_line(source)) else { return };
        if start == NO_LINE || way.ticks[start as usize] == FAR {
            return;
        }
        let flight = self.flights.get(id);
        let mine = |bag: &&Arrival| usize::from(bag.source) == source;
        let ticks: Vec<u32> = flight.arrivals.iter().filter(mine).map(|bag| bag.tick).collect();
        let is_read =
            self.known().is_some_and(|known| known.blind_store(id, Some(source as u8)).is_none());
        let mut stream = Stream { ticks, row: Vec::new(), keeper: None };
        let mut spot = start as usize;
        // A shortest way comes to no place twice.
        for _ in 0..way.next.len() {
            let line = self.network.get(spot as LineId);
            if line.is_some_and(|line| line.lanes.iter().any(|lane| lane.part == target)) {
                passes.extend(&stream.ticks);
            }
            let next = way.next[spot];
            if next == spot {
                return;
            }
            let on = way.ticks[spot] - way.ticks[next];
            stream.ticks.iter_mut().for_each(|tick| *tick += on);
            let store = line.and_then(|line| match line.end {
                LineEnd::Node(part) if self.layout.part(part).spec.kind.is_store() => Some(part),
                _ => None,
            });
            if let Some(store) = store.filter(|_| is_read) {
                let lead = self.layout.part(store).spec.lead();
                let release = flight.open.saturating_sub(seconds(lead));
                self.keep_stream(&mut stream, store, target, release, (found, stays));
            }
            spot = next;
        }
    }

    /// The stream has come to a store.
    fn keep_stream(
        &self,
        stream: &mut Stream,
        store: PartId,
        target: PartId,
        release: u32,
        (found, stays): (&mut Traffic, &mut Vec<Stay>),
    ) {
        if let Some(keeper) = stream.keeper {
            if store == target {
                found.before.get_or_insert(self.layout.part(keeper).spec.cell);
            }
            return;
        }
        stream.row.push(store);
        let part = self.layout.part(store);
        let ahead = self.network.get(part.lines[OUT_FRONT]);
        if part.spec.kind == PartKind::Store && ahead.is_some_and(|line| line.rack.is_some()) {
            return;
        }
        stream.keeper = Some(store);
        let early = stream.ticks.iter().filter(|tick| **tick < release);
        if stream.row.contains(&target) {
            stays.extend(early.map(|tick| (*tick, release)));
            let row: u32 = stream.row.iter().map(|store| self.places_in(*store)).sum();
            found.room = found.room.max(row);
        }
        stream.ticks.iter_mut().for_each(|tick| *tick = release.max(*tick));
    }

    /// Bags that have room in a store, 0 for everything else.
    fn places_in(&self, id: PartId) -> u32 {
        let part = self.layout.part(id);
        match part.spec.kind {
            PartKind::Tower => TOWER_BAGS as u32,
            PartKind::Store => rates::places_of_store(&self.content),
            _ => 0,
        }
    }
}

fn most_at_once(stays: &[Stay]) -> u32 {
    let mut changes: Vec<(u32, i32)> =
        stays.iter().flat_map(|(from, until)| [(*from, 1), (*until, -1)]).collect();
    // Who leaves makes room for who comes in the same moment.
    changes.sort_unstable();
    let (mut now, mut most) = (0, 0);
    for (_, change) in changes {
        now += change;
        most = most.max(now);
    }
    most as u32
}
