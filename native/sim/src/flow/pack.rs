//! The box machine: bags of one flight get into one box, and the box is one thing from there on.
//!
//! It closes when it is full, when somebody of another flight stands in front of it, and when nobody has
//! come for a while. What does not fit into a box rides past it.

use super::{Flow, Verdict};
use crate::bag::{Bag, BagId, Nature, Screening};
use crate::event::MotionKind;
use crate::node::{BOX_BAGS, BOX_TICKS, BOX_WAIT_TICKS, Stowed};
use crate::part::PartId;
use crate::trace::{Boxed, Mark};

impl Flow<'_> {
    pub(super) fn judge_packer(&mut self, part: PartId, bag: BagId, gap: i32) -> Verdict {
        if !self.fits_in_box(bag) {
            return self.pass_front(part);
        }
        if gap > 0 {
            return Verdict::Wait;
        }
        let node = &self.layout.part(part).node;
        let flight = self.bags.get(bag).flight;
        let is_strange =
            node.stock.first().is_some_and(|first| self.bags.get(first.bag).flight != flight);
        if is_strange {
            self.layout.part_mut(part).node.turn = 1;
            return Verdict::Wait;
        }
        if self.has_place(part) { Verdict::Stow } else { Verdict::Wait }
    }

    /// Animals, long, wide and fragile bags ride by themselves, and so does the one with the ribbon. Nobody
    /// puts a bag away that security has not seen, or one that has missed its plane.
    fn fits_in_box(&self, bag: BagId) -> bool {
        let bag = self.bags.get(bag);
        let is_seen = !self.content.airport.security || bag.screening == Screening::Cleared;
        let fits = matches!(self.content.nature(bag), Nature::Plain | Nature::Soft);
        fits && is_seen && !bag.marked && !self.flights.is_late(bag.flight)
    }

    pub(super) fn step_packer(&mut self, id: PartId) {
        self.use_energy(id);
        let node = &mut self.layout.part_mut(id).node;
        if node.away == 0 {
            if node.stock.is_empty() {
                node.turn = 0;
                return;
            }
            node.wait += 1;
            if node.stock.len() < BOX_BAGS && node.turn == 0 && node.wait < BOX_WAIT_TICKS {
                return;
            }
            (node.away, node.wait) = (BOX_TICKS, 0);
            self.close_box(id);
            self.note(id, MotionKind::BoxClosing);
            return;
        }
        // It stays inside until there is room for it on the belt.
        node.away = (node.away - 1).max(1);
        if node.away == 1 && self.put_out(id, 0).is_some() {
            let node = &mut self.layout.part_mut(id).node;
            (node.away, node.turn) = (0, 0);
            self.note(id, MotionKind::BoxOut);
        }
    }

    fn close_box(&mut self, id: PartId) {
        let part = self.layout.part_mut(id);
        let mark = Mark { cell: part.spec.cell, at: self.flights.now };
        let stock = std::mem::take(&mut part.node.stock);
        let boxed = Boxed { mark, bags: stock.len() as u32 };
        let mut inside: Vec<Bag> =
            stock.into_iter().map(|stowed| self.bags.remove(stowed.bag)).collect();
        for trace in inside.iter_mut().filter_map(|bag| bag.trace.as_mut()) {
            trace.boxed = Some(boxed);
        }
        self.wishes.pack(&inside[0], boxed);
        let bag = self.bags.insert(Bag::packed(inside));
        self.layout.part_mut(id).node.stock.push(Stowed { slot: 0, bag });
    }
}
