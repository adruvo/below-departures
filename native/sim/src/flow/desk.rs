//! The rebooking desk: bags that missed their plane go on with the next one of their airline.

use super::{Flow, Verdict};
use crate::bag::BagId;
use crate::event::MotionKind;
use crate::node::REBOOK_TICKS;
use crate::part::PartId;

impl Flow<'_> {
    /// All others ride through without a stop, also those with a tag nobody has read.
    pub(super) fn judge_desk(&mut self, part: PartId, bag: BagId, gap: i32) -> Verdict {
        let details = self.bags.get(bag);
        let is_late = details.read && self.flights.is_late(details.flight);
        let next = self.flights.next_of_airline(details.flight).filter(|_| is_late);
        let Some(next) = next else { return self.pass_front(part) };
        if gap > 0 {
            return Verdict::Wait;
        }
        if self.layout.part(part).node.wait == 0 {
            self.note(part, MotionKind::Rebooking);
        }
        let verdict = self.pass_front(part);
        if !self.works(part, REBOOK_TICKS) || !matches!(verdict, Verdict::Pass(_)) {
            return Verdict::Wait;
        }
        self.layout.part_mut(part).node.wait = 0;
        let bag = self.bags.get_mut(bag);
        bag.missed = Some(bag.home());
        bag.flight = next;
        self.note(part, MotionKind::Rebooked);
        verdict
    }
}
