//! What only looks like the reason: a bag that stands because it is late itself, and a hall belt that would be
//! quick enough.

use super::{Cause, Spot};
use crate::bag::Bag;
use crate::flight::Arrival;
use crate::grid::Cell;
use crate::rates;
use crate::world::World;

impl World {
    /// A bag whose plane is gone stands at `cell`, and others wait behind it.
    pub(super) fn behind_late(&self, bag: &Bag, cell: Cell) -> Spot {
        // A mistake in the plan made it late: that is the thing to mend. Else it stands there for ever, and
        // those behind it wait because nothing takes it away.
        let why = self.judge_late(bag);
        let flight = why.flights.first().copied();
        let is_theirs = matches!(why.cause, Cause::ShutGate | Cause::RackMixed);
        if why.cause.is_plan() || is_theirs {
            Spot { flight: flight.filter(|_| is_theirs), ..Spot::new(why.cause, why.place) }
        } else {
            Spot::new(Cause::MissedBags, cell).of(bag.flight)
        }
    }

    /// Bags wait in a hall although its first belt takes more in a minute than ever come: something further on
    /// held them up, and the belt is not to blame.
    pub(super) fn is_easy(&self, spot: Spot) -> bool {
        let sources = &self.content.airport.sources;
        let Some(hall) = sources.iter().position(|source| source.cell == spot.cell) else {
            return false;
        };
        let Some(line) = self.network.get(self.source_line(hall)) else { return false };
        let kind = self.layout.part(line.lanes[0].part).spec.kind;
        let mine = |bag: &&Arrival| usize::from(bag.source) == hall;
        let arrivals = self.flights.active().flat_map(|(_, flight)| flight.arrivals.iter());
        let peak = rates::busiest_minute(arrivals.filter(mine).map(|bag| bag.tick).collect());
        spot.cause == Cause::TooSlow
            && rates::of(&self.content, kind).is_some_and(|takes| peak <= takes)
    }
}
