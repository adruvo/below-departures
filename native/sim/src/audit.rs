//! Counts what is there, and checks that nothing got lost: every bag is in exactly one place and no two bags overlap.

use std::collections::BTreeMap;

use crate::bag::BagId;
use crate::line::NO_LINE;
use crate::world::World;

impl World {
    /// Cells covered by the player's parts.
    pub fn tiles(&self) -> u32 {
        let parts = self.layout.iter().filter(|(_, part)| !part.spec.kind.is_fixed());
        parts.map(|(_, part)| part.spec.cells().count() as u32).sum()
    }

    /// The first thing that is wrong, `Ok` when all is well. Used by tests and by the replay
    /// tool; costs one look at every bag.
    pub fn audit(&self) -> Result<(), String> {
        let mut places: BTreeMap<BagId, u32> = BTreeMap::new();
        let waiting = self.queues.iter().flatten().copied();
        let stock = self.layout.iter().flat_map(|(_, part)| part.node.inside());
        for bag in self.network.bags().chain(waiting).chain(stock) {
            *places.entry(bag).or_insert(0) += 1;
        }
        for id in self.bags.ids() {
            match places.remove(&id) {
                Some(1) => {}
                Some(count) => return Err(format!("bag {id} is in {count} places")),
                None => return Err(format!("bag {id} is nowhere")),
            }
        }
        if let Some((id, _)) = places.first_key_value() {
            return Err(format!("bag {id} left but still lies somewhere"));
        }
        self.audit_lines()?;
        self.audit_counts()
    }

    fn audit_lines(&self) -> Result<(), String> {
        for (id, line) in self.network.iter() {
            let key = line.key();
            let mut last = line.length;
            for (item, front) in line.fronts() {
                if item.gap < 0 || front > last || front < 0 {
                    return Err(format!("line {key:?}: bags overlap at {front}"));
                }
                last = front - item.length;
            }
            if last != line.tail() {
                return Err(format!("line {key:?}: tail {} is not {last}", line.tail()));
            }
            for lane in &line.lanes {
                if self.layout.part(lane.part).lines[lane.slot] != id {
                    return Err(format!("line {key:?}: lane at {:?} is not linked", lane.cell));
                }
            }
        }
        for (_, part) in self.layout.iter() {
            for id in part.lines.iter().filter(|id| **id != NO_LINE) {
                if self.network.get(*id).is_none() {
                    return Err(format!("part at {:?} points to a dead line", part.spec.cell));
                }
            }
        }
        Ok(())
    }

    /// Checked in so far today = still here + loaded + lost.
    fn audit_counts(&self) -> Result<(), String> {
        let mut here: BTreeMap<u8, u32> = BTreeMap::new();
        for id in self.bags.ids() {
            let bag = self.bags.get(id);
            *here.entry(bag.home()).or_insert(0) += bag.count();
        }
        for bag in self.in_hands() {
            *here.entry(bag.home()).or_insert(0) += 1;
        }
        for (id, flight) in self.flights.active() {
            let here = here.get(&id).copied().unwrap_or(0);
            let known = here + flight.loaded + flight.lost;
            if known != flight.next as u32 {
                return Err(format!("flight {id}: {} checked in, {known} known", flight.next));
            }
        }
        Ok(())
    }
}
