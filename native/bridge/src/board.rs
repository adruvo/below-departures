//! The board of the day: flights, what goes wrong, and how much is coming.

use godot::prelude::*;
use sim::flight::Phase;
use sim::grid::Cell;
use sim::incident::{Choice, Effect, Incident};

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

#[derive(serde::Serialize)]
struct IncidentView<'a> {
    id: &'a str,
    #[serde(skip_serializing_if = "Option::is_none")]
    story: Option<&'a str>,
    effects: Vec<&'a Effect>,
    #[serde(skip_serializing_if = "Option::is_none")]
    place: Option<Cell>,
    is_over: bool,
    /// What can be answered right now, and until which tick.
    #[serde(skip_serializing_if = "Option::is_none")]
    choices: Option<&'a [Choice]>,
    #[serde(skip_serializing_if = "Option::is_none")]
    until: Option<u32>,
    #[serde(skip_serializing_if = "Option::is_none")]
    answer: Option<&'a str>,
}

#[derive(serde::Serialize)]
struct FailingView {
    cell: Cell,
    at: u32,
    until: u32,
}

impl SimWorld {
    fn view_of<'a>(&'a self, incident: &'a Incident) -> IncidentView<'a> {
        let world = self.world();
        let effects = world.effects.iter().filter(|active| active.by == incident.id);
        let effects: Vec<&Effect> = effects.map(|active| &active.effect).collect();
        let asks = world.question(&incident.id);
        IncidentView {
            id: &incident.id,
            story: world.content.incident(&incident.id).and_then(|def| def.story.as_deref()),
            place: effects.iter().find_map(|effect| world.place_of(effect)),
            effects,
            is_over: world.is_incident_over(&incident.id),
            choices: asks.map(|asks| &asks.choices[..]),
            until: incident.rings.map(|(_, until)| until).filter(|_| asks.is_some()),
            answer: incident.answer.as_deref(),
        }
    }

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

    /// What happens today, as far as anybody knows of it: `id`, `story`, `effects` with ticks of the day
    /// (`sim::incident::Effect`), `place` where there is one, `is_over`. While somebody waits for an
    /// answer `choices` and `until` (not for a page at night), afterwards `answer`.
    #[func]
    fn incidents(&self) -> Array<Variant> {
        let world = self.world();
        let known = world.incidents.iter().filter(|one| world.is_incident_known(&one.id));
        known.map(|incident| to_variant(&self.view_of(incident))).collect()
    }

    /// Belts whose motor smokes or stands still.
    #[func]
    fn failing(&self) -> Array<Variant> {
        let view = |(cell, at, until)| to_variant(&FailingView { cell, at, until });
        self.world().failing().map(view).collect()
    }

    /// Bags and the busiest minute of the coming day, per opening and per gate: see
    /// `sim::rates::Forecast`.
    #[func]
    fn forecast(&self) -> VarDictionary {
        to_dictionary(&self.world().forecast())
    }
}
