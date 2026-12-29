//! Sorter loops: bags get on empty trays and are tipped off at their exit.

use super::{Flow, WAYS_IN};
use crate::bag::{BagId, Nature};
use crate::event::{Loss, MotionKind};
use crate::line::NO_LINE;
use crate::part::PartId;
use crate::ring::TRAY_TICKS;
use crate::units::{HALF, LONGEST_BAG};

impl Flow<'_> {
    pub(super) fn step_ring(&mut self, index: usize) {
        self.network.rings[index].rotate();
        for tile in 0..self.network.rings[index].tiles.len() {
            let place = self.network.rings[index].tiles[tile];
            if !place.station {
                continue;
            }
            self.watch_trays(index, tile);
            let round = self.network.rings[index].tiles.len() as u32 * TRAY_TICKS;
            if let Some(bag) = self.network.rings[index].trays[tile]
                && self.tip_off(place.part, bag, round)
            {
                self.network.rings[index].trays[tile] = None;
            }
            if let Some(bag) = self.network.rings[index].trays[tile] {
                self.saw_pass(bag, place.part);
            } else if let Some(bag) = self.take_on(place.part) {
                self.network.rings[index].trays[tile] = Some(bag);
                self.saw_tray(bag, index, tile);
            }
        }
    }

    /// Tips a bag off its tray when the exit here wants it and has room.
    fn tip_off(&mut self, part: PartId, id: BagId, round: u32) -> bool {
        let spec = &self.layout.part(part).spec;
        let bag = self.bags.get(id);
        self.passers.note(spec.cell, bag, self.flights);
        let is_overflow = spec.is_watching();
        let sees_jam = || self.layout.part(part).node.sees_jam();
        let wanted = spec.rule().is_some_and(|rule| rule.matches(bag, self.flights))
            && (!is_overflow || sees_jam());
        let Some(line) = self.lane(part, spec.exit_side().0).filter(|_| wanted) else {
            return false;
        };
        let room = self.room(line, LONGEST_BAG);
        if room < bag.length / 2 {
            if !is_overflow {
                self.refused.push((id, line, round));
            }
            return false;
        }
        let (length, front, nature) = (bag.length, bag.length / 2, self.nature(id));
        self.note(part, MotionKind::Pushed);
        if is_overflow {
            self.skim(part);
        }
        if self.push_bursts(id, part) {
            self.leave(id, self.layout.part(part).spec.cell, Err(Loss::Burst));
            return true;
        }
        if nature == Nature::Fragile {
            self.harm(id, part, Loss::Broken);
        }
        self.network.line_mut(line).push(id, length, front, nature);
        self.network.line_mut(line).from = NO_LINE;
        self.saw_drop(id, part);
        self.saw_line(id, line);
        true
    }

    /// Takes a waiting bag onto an empty tray. Long bags do not fit and stay where they are.
    fn take_on(&mut self, part: PartId) -> Option<BagId> {
        for slot in WAYS_IN {
            let Some(line) = self.lane(part, slot) else { continue };
            let Some(head) = self.network.line(line).head().copied() else { continue };
            if head.gap <= HALF && !matches!(head.nature, Nature::Long | Nature::Bulky) {
                self.take_off(line);
                return Some(head.bag);
            }
        }
        None
    }
}
