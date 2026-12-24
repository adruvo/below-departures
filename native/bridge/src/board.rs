//! What the boards ask for: flights, queues, what goes wrong and how much is coming.

use godot::prelude::*;
use sim::flight::Phase;

use crate::SimWorld;
use crate::convert::{to_dictionary, to_variant};

/// Numbers in one row of [`SimWorld::board`].
const ROW: i64 = 13;

#[derive(serde::Serialize)]
struct FlightView {
    id: u8,
    stand: u8,
    /// Opening its bags come from.
    hall: u8,
    /// Whether the gate is on the board. Else `stand` is only what the player planned.
    is_known: bool,
    /// Gates it may leave from while nobody knows which one it will be.
    maybe: Vec<u8>,
    /// Its bags come from planes that have just landed.
    is_transfer: bool,
    phase: Phase,
    open: u32,
    close: u32,
    planned: u32,
    checked_in: u32,
    loaded: u32,
    lost: u32,
}

impl SimWorld {
    fn is_transfer(&self, source: u8) -> bool {
        self.world().content.airport.sources[usize::from(source)].hatch
    }
}

#[godot_api(secondary)]
impl SimWorld {
    /// Flights of the day, sorted by the time their chutes open.
    #[func]
    fn flights(&self) -> Array<Variant> {
        let flights = &self.world().flights;
        let mut views: Vec<FlightView> = flights
            .active()
            .map(|(id, flight)| FlightView {
                id,
                stand: flight.stand,
                hall: flight.source,
                is_known: flights.known_gate(id).is_some(),
                maybe: self.world().maybe_gates(id),
                is_transfer: self.is_transfer(flight.source),
                phase: flights.phase(id),
                open: flight.open,
                close: flight.close,
                planned: flight.arrivals.len() as u32,
                checked_in: flight.next as u32,
                loaded: flight.loaded,
                lost: flight.lost,
            })
            .collect();
        views.sort_by_key(|view| (view.close, view.id));
        views.iter().map(to_variant).collect()
    }

    /// How many numbers a row of `board` has.
    #[func]
    fn board_row() -> i64 {
        ROW
    }

    /// The same flights in plain numbers, for whoever looks several times a second. A row is: flight,
    /// phase as in `sim::flight::Phase`, gate or -1 while nobody knows it, the first and the last gate
    /// it may be then, opens, closes, planned, checked in, on board, lost, bags below that cannot get
    /// there in time any more, hall.
    #[func]
    fn board(&self) -> PackedInt32Array {
        let world = self.world();
        let flights = &world.flights;
        let doomed = world.doomed();
        let mut active: Vec<_> = flights.active().collect();
        active.sort_by_key(|(id, flight)| (flight.close, *id));
        let row = |(id, flight): (u8, &sim::flight::Flight)| -> [i32; ROW as usize] {
            let known = flights.known_gate(id).map(i32::from);
            let maybe = if known.is_some() { Vec::new() } else { world.maybe_gates(id) };
            let end = |gate: Option<&u8>| gate.map_or(-1, |gate| i32::from(*gate));
            [
                i32::from(id),
                flights.phase(id) as i32,
                known.unwrap_or(-1),
                end(maybe.first()),
                end(maybe.last()),
                flight.open as i32,
                flight.close as i32,
                flight.arrivals.len() as i32,
                flight.next as i32,
                flight.loaded as i32,
                flight.lost as i32,
                doomed[usize::from(id)] as i32,
                i32::from(flight.source),
            ]
        };
        active.into_iter().flat_map(row).collect()
    }

    /// What the purse shows, in plain numbers: money, stamps, contracts on target, the day that runs or
    /// comes next, whether the airport stays open for good, how many kinds of parts are for sale.
    #[func]
    fn till(&self) -> PackedInt32Array {
        let books = &self.world().books;
        let met = books.signed.iter().filter(|signed| signed.met).count();
        [
            books.money as i32,
            books.stamps as i32,
            met as i32,
            books.day as i32,
            i32::from(books.endless),
            books.parts.len() as i32,
        ]
        .into_iter()
        .collect()
    }

    /// Queues of this moment with what holds them up, the longest first: see `sim::cause::Damage`.
    #[func]
    fn holdups(&mut self) -> Array<Variant> {
        self.world_mut().holdups_now().iter().map(to_variant).collect()
    }

    /// What the board announces for the day, empty on a quiet one: see `sim::trouble::Trouble`.
    #[func]
    fn trouble(&self) -> VarDictionary {
        self.world().trouble.as_ref().map(to_dictionary).unwrap_or_default()
    }

    /// Whether the trouble of today is behind us, see `World::is_trouble_over`.
    #[func]
    fn is_trouble_over(&self) -> bool {
        self.world().is_trouble_over()
    }

    /// The belt whose motor smokes or stands still, empty when all are fine.
    #[func]
    fn failing(&self) -> VarDictionary {
        self.world().failing.as_ref().map(to_dictionary).unwrap_or_default()
    }

    /// Bags and the busiest minute of the coming day, per opening and per gate: see
    /// `sim::rates::Forecast`.
    #[func]
    fn forecast(&self) -> VarDictionary {
        to_dictionary(&self.world().forecast())
    }
}
