//! The rebooking counter upstairs: bags that missed their plane go on with the next one of their airline.

use super::Flow;
use crate::bag::BagId;
use crate::event::MotionKind;
use crate::part::PartId;

impl Flow<'_> {
    /// The counter sends new tags down to every reader.
    pub(super) fn rebook(&mut self, part: PartId, bag: BagId) {
        let flight = self.bags.get(bag).flight;
        if !self.rebooks || !self.flights.is_late(flight) {
            return;
        }
        let Some(next) = self.flights.next_of_airline(flight) else { return };
        let bag = self.bags.get_mut(bag);
        bag.missed = Some(bag.home());
        bag.flight = next;
        self.note(part, MotionKind::Rebooked);
    }
}
