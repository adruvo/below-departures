//! The board of the day: flights, what goes wrong, and how much is coming.

use godot::prelude::*;
use sim::flight::Phase;

use crate::SimWorld;
use crate::convert::{to_dictionary, to_variant};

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
