//! The big plan for an airport without security that owns all its land. Bags of the first hall
//! ride straight past the gates. Everything else goes round on a sorter loop: bags that come too
//! early wait in racks beside their gate, and get back on the loop a few steps before it when it
//! opens.
//!
//! ```text
//!          gate      gate      gate
//!            |         |         |
//!  A-+-D-----D---------D---------D----lost   main belt, diverters by flight
//!    | |  +-E---------E---------E----+       top row runs west, exits to the main belt
//!    | +->|  | | | | | | | | | | | | |       racks, east of their gate
//!  B-+--->|  | | | | | | | | | | | | |
//!         +L-E-E-E-E-E-E-E-E-E-E-E-E-+       bottom row runs east
//!          |
//!         lost and found
//! ```

use sim::grid::{Cell, Dir};
use sim::part::{PartKind, PartSpec};
use sim::planner;
use sim::rule::{Rule, Status};
use sim::units::seconds;
use sim::world::World;

use crate::bot;
use crate::comb::{columns, leg, put};

/// Row of the belt that passes all gates.
const MAIN: i16 = 7;
const TOP: i16 = 8;
const BOTTOM: i16 = 14;
const LEFT: i16 = 4;
const RIGHT: i16 = 43;
/// Size of the only floor this plan fits.
const FLOOR: (i16, i16) = (44, 20);

/// Bags that fit into one rack.
const RACK: usize = 15;
/// Time a rack needs to get empty after its gate has opened.
const EMPTYING_SECONDS: u32 = 12;

/// Columns where a pillar stands in the way of a rack.
const PILLARS: [i16; 2] = [13, 27];

/// Nothing when the plan does not fit or some of its parts are still locked.
pub fn draw(world: &World) -> Vec<PartSpec> {
    let parts = [PartKind::SorterTrack, PartKind::Store, PartKind::ExpressBelt];
    let is_open = parts.iter().all(|kind| world.books.parts.contains(kind));
    if !is_open || world.layout.size() != FLOOR || world.content.airport.security {
        return Vec::new();
    }
    let mut place = planner::ring(Cell::new(LEFT, TOP), Cell::new(RIGHT, BOTTOM), false);
    place.extend(leg(PartKind::ExpressBelt, &[(1, 5), (2, 5), (2, MAIN), (RIGHT - 1, MAIN)]));
    put(&mut place, PartSpec::new(PartKind::Reader, Cell::new(2, MAIN - 1), Dir::South));
    let to_loop = PartSpec::new(PartKind::Diverter, Cell::new(LEFT - 1, MAIN), Dir::East);
    put(&mut place, to_loop.with_rule(Rule::status(Status::Early)));
    place.extend(leg(
        PartKind::ExpressBelt,
        &[(LEFT - 1, TOP), (LEFT - 1, TOP + 1), (LEFT, TOP + 1)],
    ));
    place.push(PartSpec::new(PartKind::ExpressBelt, Cell::new(RIGHT - 1, MAIN), Dir::North));
    place.push(PartSpec::new(PartKind::LostFound, Cell::new(RIGHT - 1, MAIN - 1), Dir::North));
    place.extend(leg(PartKind::ExpressBelt, &[(1, 10), (LEFT, 10)]));
    put(&mut place, PartSpec::new(PartKind::Reader, Cell::new(LEFT - 1, 10), Dir::East));
    put(&mut place, exit(LEFT + 1, BOTTOM, false).with_rule(Rule::status(Status::Late)));
    place.push(PartSpec::new(PartKind::LostFound, Cell::new(LEFT + 1, BOTTOM + 1), Dir::South));
    let columns = columns(world);
    for (x, flights) in &columns {
        put(&mut place, exit(x - 1, TOP, false).with_rule(Rule::flights(flights.clone())));
        let turn_off = PartSpec::new(PartKind::Diverter, Cell::new(*x, MAIN), Dir::East);
        put(&mut place, turn_off.mirrored(true).with_rule(Rule::flights(flights.clone())));
        place.extend(leg(PartKind::ExpressBelt, &[(*x, MAIN - 1), (*x, 0)]));
    }
    for (x, flights) in columns {
        add_racks(world, &mut place, x, &flights);
    }
    place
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
fn add_racks(world: &World, place: &mut Vec<PartSpec>, gate: i16, flights: &[u8]) {
    let gates = world.content.airport.stands.iter().map(|stand| stand.cell.x);
    let end = gates.filter(|x| *x > gate).min().map_or(RIGHT, |next| next - 1);
    let mut columns = (gate..end).filter(|x| !PILLARS.contains(x));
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

fn early_bags(world: &World, flight: u8) -> usize {
    let flight = world.flights.get(flight);
    flight.arrivals.iter().filter(|arrival| arrival.tick < flight.open).count()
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
