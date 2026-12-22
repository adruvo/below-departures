//! The plan of a baggage hall with security. Every check-in hall splits its bags over a few
//! scanner lanes; a bag that raises the alarm leaves its scanner to the side, takes the second
//! look and joins its lane again. What is clean meets on the main belt of [`crate::comb`].
//!
//! ```text
//!   hall --S-- scanner ------+--- main belt
//!          |      |          |
//!          |      +- second -+
//!          +-- scanner ...
//! ```

use sim::grid::{Cell, Dir};
use sim::part::{PartKind, PartSpec};
use sim::world::World;

use crate::comb::{self, MAIN_ROW, Style, leg, put};

/// Rows of the scanner lanes of each hall. A lane needs three rows: its own and two for the
/// second look below.
const LANES: [&[i16]; 2] = [&[4, 7, 10], &[13, 16]];
const SPLITTER: i16 = 2;
const SCANNER: i16 = 4;
/// Column where all lanes meet.
const GATHER: i16 = 9;

pub fn draw(world: &World, style: Style) -> Vec<PartSpec> {
    let mut place = comb::branches(world, style, GATHER + 1);
    for (hall, lanes) in world.content.airport.sources.iter().zip(LANES) {
        let row = hall.cell.y;
        place.extend(leg(style.main, &[(1, row), (SPLITTER, row)]));
        for lane in lanes {
            place.extend(scanner_lane(style.main, row, *lane));
        }
        put(&mut place, PartSpec::new(PartKind::Splitter, Cell::new(SPLITTER, row), Dir::East));
    }
    for (from, to) in [(LANES[0][0], MAIN_ROW), (LANES[1][1], MAIN_ROW)] {
        place.extend(leg(style.main, &[(GATHER, from), (GATHER, to)]));
    }
    place.push(PartSpec::new(style.main, Cell::new(GATHER, MAIN_ROW), Dir::East));
    place
}

fn scanner_lane(belt: PartKind, hall: i16, row: i16) -> Vec<PartSpec> {
    let mut place = leg(belt, &[(SPLITTER, hall), (SPLITTER, row), (SCANNER, row)]);
    // The way to the lane starts beside the splitter, not on it.
    place.retain(|spec| spec.cell != Cell::new(SPLITTER, hall));
    place.push(PartSpec::new(PartKind::Scanner, Cell::new(SCANNER, row), Dir::East));
    place.extend(leg(belt, &[(SCANNER + 3, row), (GATHER, row)]));
    place.push(PartSpec::new(belt, Cell::new(SCANNER + 1, row + 1), Dir::East));
    place.push(PartSpec::new(PartKind::SecondLook, Cell::new(SCANNER + 2, row + 1), Dir::East));
    place.push(PartSpec::new(belt, Cell::new(SCANNER + 4, row + 1), Dir::North));
    place
}
