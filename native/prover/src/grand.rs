//! The big plan for an airport without security that owns all its land. Bags of the first hall
//! ride past the gates on the main belt of [`crate::comb`] and wait in fans of racks. Those of
//! the other halls go round on a sorter loop: when they come too early they wait in racks inside
//! the loop, and get back on it a few steps before their gate when it opens.
//!
//! ```text
//!          gate      gate      gate
//!        fan of    fan of    fan of
//!         racks     racks     racks
//!  A---------D---------D---------D----lost   main belt, diverters by flight
//!       +-E---------E---------E----+         top row runs west, exits to the main belt
//!  B--->|  | | | | | | | | | | | | |         racks, east of their gate
//!  C--->|  | | | | | | | | | | | | |
//!       +L-E-E-E-E-E-E-E-E-E-E-E-E-+         bottom row runs east
//!        |
//!       lost and found
//! ```

use sim::grid::{Cell, Dir};
use sim::part::{PartKind, PartSpec};
use sim::planner;
use sim::rule::{Rule, Status};
use sim::units::seconds;
use sim::world::World;

use crate::bot;
use crate::comb::{self, Gate, RACK, Style, early_bags, leg, put};

/// The main belt above the loop, and the loop. One row is left free below the main belt, for its lost and found.
const MAIN_ROW: i16 = 9;
const TOP: i16 = MAIN_ROW + 2;
const BOTTOM: i16 = TOP + 6;
const LEFT: i16 = 4;
/// Time a rack needs to get empty after its gate has opened.
const EMPTYING_SECONDS: u32 = 12;

/// Nothing when the plan does not fit or some of its parts are still locked.
pub fn draw(world: &World, style: Style) -> Vec<PartSpec> {
    let airport = &world.content.airport;
    let is_open = [PartKind::SorterTrack, PartKind::Store]
        .iter()
        .all(|kind| world.books.parts.contains(kind));
    let right = airport.size.0 - 1;
    let corner = Cell::new(right, BOTTOM + 2);
    if style.main_row() != MAIN_ROW
        || style.split
        || !is_open
        || airport.security
        || !world.layout.is_usable(corner)
    {
        return Vec::new();
    }
    let belt = style.main;
    let mut place = comb::branches(world, style, 3);
    let first = airport.sources[0].cell.y;
    place.extend(leg(belt, &[(1, first), (2, first), (2, MAIN_ROW), (3, MAIN_ROW)]));
    // The way out for late bags of the main belt would stand on the loop.
    let on_loop = |spec: &PartSpec| spec.cells().any(|cell| cell.y >= TOP);
    place.retain(|spec| !on_loop(spec));
    put(&mut place, PartSpec::new(belt, Cell::new(LEFT, MAIN_ROW), Dir::East));
    let end = place.iter().position(|spec| spec.kind == PartKind::LostFound);
    end.map(|end| place.remove(end));
    let gates = comb::gates(world, style);
    let last = comb::end_of_main(&gates);
    place.push(PartSpec::new(PartKind::LostFound, Cell::new(last, MAIN_ROW), Dir::East));

    place.extend(planner::ring(Cell::new(LEFT, TOP), Cell::new(right, BOTTOM), false));
    for hall in &airport.sources[1..] {
        let row = hall.cell.y;
        place.extend(leg(belt, &[(1, row), (LEFT, row)]));
        put(&mut place, PartSpec::new(PartKind::Reader, Cell::new(LEFT - 1, row), Dir::East));
    }
    put(&mut place, exit(LEFT + 1, BOTTOM, false).with_rule(Rule::status(Status::Late)));
    place.push(PartSpec::new(PartKind::LostFound, Cell::new(LEFT + 1, BOTTOM + 1), Dir::South));
    let from_loop: Vec<(i16, Vec<u8>)> =
        gates.iter().filter_map(|gate| of_lower_halls(world, gate)).collect();
    for (x, flights) in &from_loop {
        let rule = Rule::flights(flights.clone());
        put(&mut place, exit(x - 1, TOP, false).with_rule(rule));
        place.push(PartSpec::new(belt, Cell::new(x - 1, TOP - 1), Dir::North));
    }
    if style.racks {
        place = comb::with_fans(world, place, style);
        for (x, flights) in from_loop {
            add_racks(world, &mut place, x, right, &flights);
        }
    }
    place
}

/// Column of a gate and those of its flights that the loop has to serve.
fn of_lower_halls(world: &World, gate: &Gate) -> Option<(i16, Vec<u8>)> {
    let flights: Vec<u8> = gate.flights().filter(|id| world.flights.get(*id).source > 0).collect();
    (!flights.is_empty()).then_some((gate.x, flights))
}

/// An exit of the loop. `left` as seen by a tray that comes along.
fn exit(x: i16, y: i16, left: bool) -> PartSpec {
    let dir = if y == TOP { Dir::West } else { Dir::East };
    PartSpec::new(PartKind::SorterExit, Cell::new(x, y), dir).mirrored(left)
}

/// One rack: its column and the flights that wait in it, one after the other.
struct Rack {
    x: i16,
    flights: Vec<u8>,
}

/// Racks for the flights of the gate in column `gate` whose bags come before it opens, as many
/// as there is room and money for. Flights that never wait at the same time share them.
fn add_racks(world: &World, place: &mut Vec<PartSpec>, gate: i16, right: i16, flights: &[u8]) {
    let stands = world.content.airport.stands.iter().map(|stand| stand.cell.x);
    let end = stands.filter(|x| *x > gate).min().map_or(right, |next| next - 1);
    let is_free =
        |x: &i16| (TOP + 1..BOTTOM).all(|y| world.layout.is_usable(Cell::new(*x, y))) && *x > LEFT;
    let mut columns = (gate..end).filter(is_free);
    let mut racks: Vec<Rack> = Vec::new();
    for id in flights {
        let mut left = early_bags(world, *id).div_ceil(RACK);
        for rack in &mut racks {
            if left > 0 && rack.flights.iter().all(|other| !wait_together(world, *id, *other)) {
                rack.flights.push(*id);
                left -= 1;
            }
        }
        racks.extend(columns.by_ref().take(left).map(|x| Rack { x, flights: vec![*id] }));
    }
    for rack in racks {
        let mut with_rack = place.clone();
        put(&mut with_rack, exit(rack.x, BOTTOM, true).with_rule(Rule::flights(rack.flights)));
        let start = Cell::new(rack.x, BOTTOM - 1);
        with_rack.push(PartSpec::new(PartKind::Store, start, Dir::North));
        if !is_affordable(world, &with_rack) {
            return;
        }
        *place = with_rack;
    }
}

/// From the first bag of a flight until its last one has left the rack.
fn waiting_time(world: &World, flight: u8) -> (u32, u32) {
    let flight = world.flights.get(flight);
    let first = flight.arrivals.first().map_or(flight.open, |arrival| arrival.tick);
    (first, flight.open + seconds(EMPTYING_SECONDS))
}

fn wait_together(world: &World, a: u8, b: u8) -> bool {
    let (a, b) = (waiting_time(world, a), waiting_time(world, b));
    a.0 < b.1 && b.0 < a.1
}

fn is_affordable(world: &World, place: &[PartSpec]) -> bool {
    world.check(&bot::rebuild(world, place.to_vec())).is_ok()
}
