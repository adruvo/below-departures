//! The plan of a baggage hall with security. Every check-in hall shares its bags out over a few
//! scanner lanes, more of them the more bags it has; a bag that raises the alarm leaves its
//! scanner to the side, takes the second look and joins its lane again. What is clean meets on
//! the main belt of [`crate::comb`].
//!
//! ```text
//!          +-- scanner ------+
//!          |      +- second -+
//!   hall --S-- scanner ------+
//!          |      +- second -+--- main belt
//!          S-- scanner ------+
//!          |      ...
//! ```

use sim::grid::{Cell, Dir};
use sim::part::{PartKind, PartSpec};
use sim::world::World;

use crate::bot;
use crate::comb::{self, MAIN_ROW, Style, leg, put};

/// Column where the bags of a hall are shared out, of the scanners, and where all lanes meet.
const SHARE: i16 = 2;
const SCANNER: i16 = 4;
const GATHER: i16 = 9;
/// Rows a lane needs: its own, two for the second look below. Lanes of a hall lie this far apart.
const LANE_ROWS: i16 = 3;
/// A lane more is worth its money when each of the others has more bags than this.
const BAGS_A_LANE: usize = 50;

/// A check-in hall that is used today, with the rows of its lanes.
#[derive(Clone, Debug)]
struct Hall {
    row: i16,
    bags: usize,
    lanes: Vec<i16>,
}

pub fn draw(world: &World, style: Style) -> Vec<PartSpec> {
    let mut halls = halls(world);
    let mut place = with_lanes(world, style, &halls);
    while let Some(more) = one_lane_more(world, &halls) {
        let wider = with_lanes(world, style, &more);
        if world.check(&bot::rebuild(world, wider.clone())).is_err() {
            break;
        }
        (halls, place) = (more, wider);
    }
    if style.racks { comb::with_fans(world, place, style.branch) } else { place }
}

fn halls(world: &World) -> Vec<Hall> {
    let sources = world.content.airport.sources.iter().enumerate();
    sources
        .map(|(id, opening)| {
            let mine = world.flights.active().filter(|(_, flight)| flight.source as usize == id);
            let bags = mine.map(|(_, flight)| flight.arrivals.len()).sum();
            Hall { row: opening.cell.y, bags, lanes: vec![opening.cell.y] }
        })
        .filter(|hall| hall.bags > 0)
        .collect()
}

/// The hall with the most bags in front of each scanner gets another one, below or above those
/// it has. `None` when no hall needs one or has room for it.
fn one_lane_more(world: &World, halls: &[Hall]) -> Option<Vec<Hall>> {
    let is_free = |row: i16| {
        let taken = halls.iter().flat_map(|hall| &hall.lanes);
        taken.copied().all(|other| (other - row).abs() >= LANE_ROWS)
            && (row..row + 2)
                .all(|y| (SHARE..=GATHER).all(|x| world.layout.is_usable(Cell::new(x, y))))
    };
    let next_row = |hall: &Hall| {
        let below = hall.lanes.iter().max()? + LANE_ROWS;
        let above = hall.lanes.iter().min()? - LANE_ROWS;
        [above, below].into_iter().find(|row| is_free(*row))
    };
    let share = |hall: &Hall| hall.bags / hall.lanes.len();
    let (index, row) = halls
        .iter()
        .enumerate()
        .filter(|(_, hall)| share(hall) > BAGS_A_LANE)
        .filter_map(|(index, hall)| next_row(hall).map(|row| (index, row)))
        .max_by_key(|(index, _)| share(&halls[*index]))?;
    let mut more = halls.to_vec();
    more[index].lanes.push(row);
    Some(more)
}

fn with_lanes(world: &World, style: Style, halls: &[Hall]) -> Vec<PartSpec> {
    let mut place = comb::branches(world, style, GATHER + 1);
    for hall in halls {
        place.extend(leg(style.main, &[(1, hall.row), (SHARE, hall.row)]));
        for lane in &hall.lanes {
            place.extend(scanner_lane(style.main, *lane));
        }
        place.extend(share_out(style.main, hall));
    }
    let rows = || halls.iter().flat_map(|hall| hall.lanes.iter().copied());
    for end in [rows().min(), rows().max()].into_iter().flatten() {
        place.extend(leg(style.main, &[(GATHER, end), (GATHER, MAIN_ROW)]));
    }
    place.push(PartSpec::new(style.main, Cell::new(GATHER, MAIN_ROW), Dir::East));
    place
}

/// The column that leads from the hall to its lanes, with a splitter wherever bags may go on.
fn share_out(belt: PartKind, hall: &Hall) -> Vec<PartSpec> {
    let first = hall.lanes.iter().copied().min().unwrap_or(hall.row);
    let last = hall.lanes.iter().copied().max().unwrap_or(hall.row);
    let mut place = Vec::new();
    for (end, dir) in [(first, Dir::North), (last, Dir::South)] {
        place.extend(leg(belt, &[(SHARE, hall.row), (SHARE, end)]));
        let between = |row: &&i16| (hall.row.min(end) + 1..hall.row.max(end)).contains(*row);
        for lane in hall.lanes.iter().filter(between) {
            put(&mut place, PartSpec::new(PartKind::Splitter, Cell::new(SHARE, *lane), dir));
        }
        put(&mut place, PartSpec::new(belt, Cell::new(SHARE, end), Dir::East));
    }
    if hall.lanes.len() > 1 {
        put(&mut place, PartSpec::new(PartKind::Splitter, Cell::new(SHARE, hall.row), Dir::East));
    }
    place
}

fn scanner_lane(belt: PartKind, row: i16) -> Vec<PartSpec> {
    let mut place = leg(belt, &[(SHARE + 1, row), (SCANNER, row)]);
    place.push(PartSpec::new(PartKind::Scanner, Cell::new(SCANNER, row), Dir::East));
    place.extend(leg(belt, &[(SCANNER + 3, row), (GATHER, row)]));
    place.push(PartSpec::new(belt, Cell::new(SCANNER + 1, row + 1), Dir::East));
    place.push(PartSpec::new(PartKind::SecondLook, Cell::new(SCANNER + 2, row + 1), Dir::East));
    place.push(PartSpec::new(belt, Cell::new(SCANNER + 4, row + 1), Dir::North));
    place
}
