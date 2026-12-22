//! Sorter loops: bags get on empty trays and are tipped off at their exit.

use super::{Flow, WAYS_IN};
use crate::bag::BagId;
use crate::event::MotionKind;
use crate::line::NO_LINE;
use crate::part::PartId;
use crate::units::{HALF, LONGEST_BAG};

impl Flow<'_> {
    pub(super) fn step_ring(&mut self, index: usize) {
        self.network.rings[index].rotate();
        for tile in 0..self.network.rings[index].tiles.len() {
            let place = self.network.rings[index].tiles[tile];
            if !place.station {
                continue;
            }
            if let Some(bag) = self.network.rings[index].trays[tile]
                && self.tip_off(place.part, bag)
            {
                self.network.rings[index].trays[tile] = None;
            }
            if self.network.rings[index].trays[tile].is_none() {
                self.network.rings[index].trays[tile] = self.take_on(place.part);
            }
        }
    }

    /// Tips a bag off its tray when the exit here wants it and has room.
    fn tip_off(&mut self, part: PartId, id: BagId) -> bool {
        let spec = &self.layout.part(part).spec;
        let bag = self.bags.get(id);
        let wanted = spec.rule().is_some_and(|rule| rule.matches(bag, self.flights));
        let Some(line) = self.lane(part, spec.exit_side().0).filter(|_| wanted) else {
            return false;
        };
        let room = self.room(line, LONGEST_BAG);
        if room < bag.length / 2 {
            return false;
        }
        let long = self.content.bag(bag.kind).long;
        let (length, front) = (bag.length, bag.length / 2);
        self.network.line_mut(line).push(id, length, front, long);
        self.network.line_mut(line).from = NO_LINE;
        self.note(part, MotionKind::Pushed);
        true
    }

    /// Takes a waiting bag onto an empty tray. Long bags do not fit and stay where they are.
    fn take_on(&mut self, part: PartId) -> Option<BagId> {
        for slot in WAYS_IN {
            let Some(line) = self.lane(part, slot) else { continue };
            let Some(head) = self.network.line(line).head().copied() else { continue };
            let long = self.content.bag(self.bags.get(head.bag).kind).long;
            if head.gap <= HALF && !long {
                self.take_off(line);
                return Some(head.bag);
            }
        }
        None
    }
}
