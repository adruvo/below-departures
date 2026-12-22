//! The plan of a baggage hall without security: one belt that passes below all stands, with a
//! diverter and a way up at each of them.
//!
//! ```text
//!      chute      chute
//!        |          |
//!   A -+ |          |
//!      | |          |
//!      +-R-L-D------D------ lost and found
//!      |   |
//!   B -+   lost and found (late bags)
//! ```

use sim::flight::Flights;
use sim::grid::{Cell, Dir};
use sim::part::{PartKind, PartSpec};
use sim::rule::{Rule, Status};
use sim::world::World;

/// Row of the main belt: far enough down for a store between it and a chute.
pub const MAIN_ROW: i16 = 7;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Style {
    pub belt: PartKind,
    /// Stores below stands whose bags come before the chute opens.
    pub stores: bool,
}

/// Column of each stand with the flights that use it today.
pub fn columns(world: &World) -> Vec<(i16, Vec<u8>)> {
    let stands = world.content.airport.stands.iter().enumerate();
    stands
        .map(|(stand, opening)| {
            let flights = flights_at(&world.flights, stand as u8);
            (opening.cell.x, flights)
        })
        .filter(|(_, flights)| !flights.is_empty())
        .collect()
}

fn flights_at(flights: &Flights, stand: u8) -> Vec<u8> {
    flights.active().filter(|(_, flight)| flight.stand == stand).map(|(id, _)| id).collect()
}

/// Belts along straight legs between corners, the last cell left out.
pub fn leg(kind: PartKind, corners: &[(i16, i16)]) -> Vec<PartSpec> {
    let mut place = Vec::new();
    for pair in corners.windows(2) {
        let (mut at, goal) = (Cell::from(pair[0]), Cell::from(pair[1]));
        while at != goal {
            let dir = match (goal.x - at.x, goal.y - at.y) {
                (dx, _) if dx > 0 => Dir::East,
                (dx, _) if dx < 0 => Dir::West,
                (_, dy) if dy > 0 => Dir::South,
                _ => Dir::North,
            };
            place.push(PartSpec::new(kind, at, dir));
            at = at.step(dir);
        }
    }
    place
}

/// Replaces whatever stands where `spec` goes.
pub fn put(place: &mut Vec<PartSpec>, spec: PartSpec) {
    let cells: Vec<Cell> = spec.cells().collect();
    place.retain(|other| other.cells().all(|cell| !cells.contains(&cell)));
    place.push(spec);
}

pub fn draw(world: &World, style: Style) -> Vec<PartSpec> {
    let mut place = branches(world, style, 3);
    let halls = world.content.airport.sources.iter().enumerate();
    let used = |hall: usize| world.flights.active().any(|(_, f)| f.source as usize == hall);
    for (_, opening) in halls.filter(|(hall, _)| used(*hall)) {
        let y = opening.cell.y;
        for spec in leg(style.belt, &[(1, y), (2, y), (2, MAIN_ROW)]) {
            put(&mut place, spec);
        }
    }
    place.push(PartSpec::new(style.belt, Cell::new(2, MAIN_ROW), Dir::East));
    place
}

/// The main belt from column `start` on, with a reader first, the way out for late bags, and
/// a branch below each stand that is used today.
pub fn branches(world: &World, style: Style, start: i16) -> Vec<PartSpec> {
    let columns = columns(world);
    let Some(last) = columns.iter().map(|(x, _)| *x).max() else { return Vec::new() };
    let mut place = leg(style.belt, &[(start, MAIN_ROW), (last + 1, MAIN_ROW)]);
    put(&mut place, PartSpec::new(PartKind::Reader, Cell::new(start, MAIN_ROW), Dir::East));
    let first = columns.iter().map(|(x, _)| *x).min().unwrap_or(last);
    if start + 1 < first {
        let late = Rule::status(Status::Late);
        let way_out = PartSpec::new(PartKind::Diverter, Cell::new(start + 1, MAIN_ROW), Dir::East);
        put(&mut place, way_out.with_rule(late));
        let lost = Cell::new(start + 1, MAIN_ROW + 1);
        place.push(PartSpec::new(PartKind::LostFound, lost, Dir::South));
    }
    place.push(PartSpec::new(PartKind::LostFound, Cell::new(last + 1, MAIN_ROW), Dir::East));
    for (x, flights) in columns {
        let early = flights.iter().any(|id| {
            let flight = world.flights.get(*id);
            flight.arrivals.first().is_some_and(|first| first.tick < flight.open)
        });
        place.extend(leg(style.belt, &[(x, MAIN_ROW - 1), (x, 0)]));
        if style.stores && early {
            let store = PartSpec::new(PartKind::Store, Cell::new(x, MAIN_ROW - 1), Dir::North);
            put(&mut place, store);
        }
        let turn_off = PartSpec::new(PartKind::Diverter, Cell::new(x, MAIN_ROW), Dir::East);
        put(&mut place, turn_off.mirrored(true).with_rule(Rule::flights(flights)));
    }
    place
}
