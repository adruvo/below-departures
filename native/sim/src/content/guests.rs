//! The calendar of an airport and those who come for one evening of it.

use std::sync::Arc;

use crate::evening::Calendar;
use crate::share::checksum;

use super::Content;

impl Content {
    /// Guests have their numbers from the first day on, so that no other flight ever changes its own.
    pub(super) fn take_calendar(&mut self, text: &str) -> Result<(), String> {
        let calendar = Calendar::read(text, self)?;
        let cards = calendar.evenings.iter().chain(&calendar.reserve);
        self.airport.flights.extend(cards.flat_map(|card| card.guests.iter().cloned()));
        let both = [self.revision.to_le_bytes(), checksum(text.as_bytes()).to_le_bytes()];
        self.revision = checksum(&both.concat());
        self.calendar = Some(Arc::new(calendar));
        Ok(())
    }
}
