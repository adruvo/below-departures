//! The foil wrapper: what breaks or bursts stops for a turn, everybody else rides through.

use super::{Flow, Verdict};
use crate::bag::{BagId, Nature};
use crate::event::MotionKind;
use crate::node::WRAP_TICKS;
use crate::part::PartId;

impl Flow<'_> {
    pub(super) fn judge_wrapper(&mut self, part: PartId, bag: BagId, gap: i32) -> Verdict {
        if !matches!(self.nature(bag), Nature::Fragile | Nature::Soft) {
            return self.pass_front(part);
        }
        if gap > 0 {
            return Verdict::Wait;
        }
        if self.layout.part(part).node.wait == 0 {
            self.note(part, MotionKind::Wrapping);
        }
        let verdict = self.pass_front(part);
        if !self.works(part, WRAP_TICKS) || !matches!(verdict, Verdict::Pass(_)) {
            return Verdict::Wait;
        }
        self.layout.part_mut(part).node.wait = 0;
        self.bags.get_mut(bag).wrapped = true;
        self.note(part, MotionKind::Wrapped);
        verdict
    }
}
