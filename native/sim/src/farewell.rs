//! The last bag of all: on the evening after the great goal one bag with a ribbon comes behind
//! everybody else, and the whole house looks at it.

use serde::Serialize;

use crate::grid::Cell;
use crate::incident::End;
use crate::world::{Time, World};

/// How far the last bag is. All of it follows from the airport as it stands, so whoever closes the
/// game in between finds it again.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize)]
pub struct Farewell {
    pub flight: u8,
    /// Every other plane is gone.
    pub is_last: bool,
    /// Where the bag is. None before it comes and after its end.
    pub at: Option<Cell>,
    pub end: Option<End>,
}

impl World {
    /// The last bag, while the day of the epilogue runs.
    pub fn farewell(&self) -> Option<Farewell> {
        let last = self.content.calendar.as_ref()?.epilogue.as_ref()?;
        let signed = |id: &String| self.books.has_signed(id);
        if self.time != Time::Day || !last.letter.contracts.iter().any(signed) {
            return None;
        }
        let waits = |(id, flight): (u8, &crate::flight::Flight)| {
            flight.arrivals.iter().any(|arrival| arrival.marked).then_some(id)
        };
        let flight = self.flights.active().find_map(waits)?;
        let now = self.flights.now;
        let is_last = self.flights.active().all(|(id, other)| id == flight || now >= other.close);
        let at = self.places().into_iter().find(|(id, _)| self.bags.get(*id).marked);
        let end = self.books.today.ribbons.last().map(|ribbon| ribbon.end);
        Some(Farewell { flight, is_last, at: at.map(|(_, cell)| cell), end })
    }
}
