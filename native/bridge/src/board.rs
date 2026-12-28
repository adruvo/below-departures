//! What the boards ask for: flights, queues, what goes wrong and how much is coming.

use std::collections::BTreeMap;

use godot::prelude::*;
use sim::flight::Phase;
use sim::grid::Cell;
use sim::incident::{Choice, Effect, Incident, Target};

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

#[derive(serde::Serialize)]
struct IncidentView<'a> {
    id: &'a str,
    #[serde(skip_serializing_if = "Option::is_none")]
    story: Option<&'a str>,
    effects: Vec<&'a Effect>,
    #[serde(skip_serializing_if = "Option::is_none")]
    place: Option<Cell>,
    is_over: bool,
    /// Somebody on shift, who says nothing before the player calls.
    is_person: bool,
    /// Whom a call is about.
    #[serde(skip_serializing_if = "Option::is_none")]
    on: Option<Target>,
    /// What can be answered right now, and until which tick.
    #[serde(skip_serializing_if = "Option::is_none")]
    choices: Option<&'a [Choice]>,
    #[serde(skip_serializing_if = "Option::is_none")]
    until: Option<u32>,
    #[serde(skip_serializing_if = "Option::is_none")]
    answer: Option<&'a str>,
}

#[derive(serde::Serialize)]
struct FailingView<'a> {
    cell: Cell,
    at: u32,
    until: u32,
    /// The incident that does it.
    by: &'a str,
}

impl SimWorld {
    fn view_of<'a>(&'a self, incident: &'a Incident) -> IncidentView<'a> {
        let world = self.world();
        let effects = world.effects.iter().filter(|active| active.by == incident.id);
        let effects: Vec<&Effect> = effects.map(|active| &active.effect).collect();
        let is_person =
            |def: &sim::incident::IncidentDef| def.asks.as_ref().is_some_and(|asks| asks.all_day);
        let def = world.content.incident(&incident.id);
        let is_person = def.is_some_and(is_person);
        let asks = world.question(&incident.id).filter(|_| !is_person);
        IncidentView {
            id: &incident.id,
            story: def.and_then(|def| def.story.as_deref()),
            place: effects.iter().find_map(|effect| world.place_of(effect)),
            effects,
            is_over: world.is_incident_over(&incident.id),
            is_person,
            on: incident.on,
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

    /// What the purse shows, in plain numbers: money, stamps, contracts that count for the goal, the day that runs or
    /// comes next, whether the airport stays open for good, how many kinds of parts are for sale.
    #[func]
    fn till(&self) -> PackedInt32Array {
        let books = &self.world().books;
        let met = books.counted(&self.world().content);
        let works = &self.world().content.airport.works;
        let saving = works.iter().position(|work| books.saving.as_ref() == Some(&work.id));
        [
            books.money as i32,
            books.stamps as i32,
            met as i32,
            books.day as i32,
            i32::from(books.endless.is_on),
            books.parts.len() as i32,
            saving.map_or(-1, |place| place as i32),
            i32::from(self.world().are_works_open()),
        ]
        .into_iter()
        .collect()
    }

    /// Queues of this moment with what holds them up, the longest first: see `sim::cause::Damage`.
    #[func]
    fn holdups(&mut self) -> Array<Variant> {
        self.world_mut().holdups_now().iter().map(to_variant).collect()
    }

    /// What happens today, as far as anybody knows of it: `id`, `story`, `effects` with ticks of the day
    /// (`sim::incident::Effect`), `place` where there is one, `is_over`. While somebody waits for an
    /// answer `choices` and `until` (not for a page at night), afterwards `answer`. `is_person` for somebody on
    /// shift, `on` for the flight and the hall that a call is about.
    #[func]
    fn incidents(&self) -> Array<Variant> {
        let world = self.world();
        let known = world.incidents.iter().filter(|one| world.is_incident_known(&one.id));
        known.map(|incident| to_variant(&self.view_of(incident))).collect()
    }

    /// Belts whose motor smokes or stands still.
    #[func]
    fn failing(&self) -> Array<Variant> {
        let view = |(cell, at, until, by)| to_variant(&FailingView { cell, at, until, by });
        self.world().failing().map(view).collect()
    }

    /// Bags and the busiest minute of the coming day, per opening and per gate: see
    /// `sim::rates::Forecast`.
    #[func]
    fn forecast(&self) -> VarDictionary {
        to_dictionary(&self.world().forecast())
    }

    /// Bags of the coming day at a hall, one number for every ten seconds.
    #[func]
    fn wave(&self, hall: i64) -> PackedInt32Array {
        let wave = u8::try_from(hall).map(|hall| self.world().wave(hall)).unwrap_or_default();
        wave.into_iter().map(|bags| bags as i32).collect()
    }

    /// What may stand in front of the desks tonight: every piece with its price.
    #[func]
    fn pieces(&self) -> VarDictionary {
        to_dictionary(&self.world().pieces().collect::<BTreeMap<_, _>>())
    }
}
