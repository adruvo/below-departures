//! One way for everybody of a hall: first through whatever the wish asks for, then along a street below the
//! gates, with a sign at every gate.

use std::collections::BTreeMap;

use sim::grid::{Cell, Dir};
use sim::part::{PartKind, PartSpec};
use sim::rule::Rule;
use sim::world::World;

use super::floor::{Floor, Goals, Step};
use super::line::{Taste, lead_to};
use super::recipe::Stage;

/// Rows of the street that are tried.
const ROWS: std::ops::Range<i16> = 2..8;

/// All plans of this kind for the flights of tomorrow, none when they come out of more than one hall.
pub(super) fn draw(world: &World, stages: &[Stage], taste: Taste) -> Vec<Vec<PartSpec>> {
    let mut gates: BTreeMap<i16, Vec<u8>> = BTreeMap::new();
    let mut halls: Vec<u8> = Vec::new();
    for (id, flight) in world.flights.active() {
        let gate = &world.content.airport.stands[usize::from(flight.stand)];
        gates.entry(gate.cell.x).or_default().push(id);
        halls.push(flight.source);
    }
    halls.dedup();
    let [hall] = halls[..] else { return Vec::new() };
    let streets = ROWS.flat_map(|row| [Dir::West, Dir::East].map(|dir| (row, dir)));
    let plans = streets.filter_map(|(row, dir)| {
        let (floor, start) = pave(world, &gates, row, dir)?;
        let goals = Goals::from([(start.0, vec![dir, dir.left(), dir.right()])]);
        lead_to(floor, usize::from(hall), stages, &goals, taste)
    });
    plans.collect()
}

/// The street with its signs and the ways up to the gates. Gives the field in which it begins.
fn pave<'a>(
    world: &'a World,
    gates: &BTreeMap<i16, Vec<u8>>,
    row: i16,
    dir: Dir,
) -> Option<(Floor<'a>, Step)> {
    let mut floor = Floor::new(world, Vec::new());
    let mut columns: Vec<i16> = gates.keys().copied().collect();
    if dir == Dir::West {
        columns.reverse();
    }
    let (first, last) = (*columns.first()?, *columns.last()?);
    let start = Cell::new(first, row).step(dir.back());
    let fields = (last - first).abs() + 1;
    floor.put((0..fields).map(|step| PartSpec::new(PartKind::Belt, start.offset(dir, step), dir)));
    for column in columns {
        let there = Cell::new(column, row);
        let part = if column == last {
            PartSpec::new(PartKind::Belt, there, Dir::North)
        } else {
            let sign = PartSpec::new(PartKind::Diverter, there, dir).mirrored(dir == Dir::East);
            sign.with_rule(Rule::flights(gates[&column].clone()))
        };
        floor.put([part]);
        let gate = Goals::from([(Cell::new(column, 0), vec![Dir::North])]);
        let way = floor.way((there.step(Dir::North), Dir::North), &gate)?;
        floor.lay(PartKind::Belt, &way);
    }
    Some((floor, (start, dir)))
}
