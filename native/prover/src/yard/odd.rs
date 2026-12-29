//! Bags that fit nowhere: a way of their own for those that go into no box, and who is too long for trays.

use sim::bag::{BagKind, Nature};
use sim::grid::{Cell, Dir};
use sim::part::{Config, PartKind, PartSpec};
use sim::rule::Rule;
use sim::world::World;

use super::{TOWER_LENGTH, TOWER_ROWS, Yard};
use crate::canvas::Canvas;

/// Seconds before the door opens in which the odd ones leave their tower.
const ODD_LEAD: u32 = 12;
/// Towers for the others where the odd ones have one.
pub(crate) const BESIDE_ODD: usize = 2;

/// Odd ones to the left into a tower of their own, everybody else to the right, through towers and a machine.
/// Both meet behind it. Returns the first column behind it.
pub(super) fn bank_apart(canvas: &mut Canvas, yard: Yard, row: i16, start: i16) -> i16 {
    let (belt, towers, [left, right]) = (yard.belt, start + 2, TOWER_ROWS.map(|side| row + side));
    let mut tower = |x: i16, y: i16, lead: u32| {
        let tower = PartSpec::new(PartKind::Tower, Cell::new(x, y), Dir::East);
        let config = if lead > 0 { Config::Lead(lead) } else { tower.config.clone() };
        canvas.put(PartSpec { config, ..tower });
    };
    tower(towers, left, ODD_LEAD);
    let count = yard.bank.size().min(BESIDE_ODD) as i16;
    for step in 0..count {
        tower(towers + step * TOWER_LENGTH, right, yard.lead);
    }
    let door = PartSpec::new(PartKind::Diverter, Cell::new(start, row), Dir::East).mirrored(true);
    canvas.put(door.with_rule(yard.odd.map(Rule::kind).unwrap_or_default()));
    canvas.lay(belt, &[(start, row - 1), (start, left), (towers, left)]);
    canvas.lay(belt, &[(start + 1, row), (start + 1, right), (towers, right)]);
    let behind = towers + count.max(1) * TOWER_LENGTH;
    let from = towers + count * TOWER_LENGTH;
    canvas.lay(belt, &[(from, right), (behind, right), (behind, row), (behind + 1, row)]);
    let mut end = behind + 1;
    if yard.packs {
        canvas.put(PartSpec::new(PartKind::BoxMachine, Cell::new(end, row), Dir::East));
        end += PartKind::BoxMachine.size().0;
    }
    canvas.lay(belt, &[(towers + TOWER_LENGTH, left), (end, left), (end, row), (end + 1, row)]);
    end + 1
}

/// The kind of bags from this hall that fits into no box.
pub fn odd(world: &World, hall: usize) -> Option<BagKind> {
    let mine = world.flights.active().filter(|(_, flight)| usize::from(flight.source) == hall);
    mine.flat_map(|(id, _)| world.content.airport.flights[usize::from(id)].mix.keys())
        .find(|kind| !matches!(world.content.bag(**kind).nature, Nature::Plain | Nature::Soft))
        .copied()
}

/// Whether some bag of the hall is too long for trays.
pub fn has_long_bags(world: &World, hall: usize) -> bool {
    let mine = world.flights.active().filter(|(_, flight)| usize::from(flight.source) == hall);
    mine.flat_map(|(id, _)| world.content.airport.flights[usize::from(id)].mix.keys())
        .any(|kind| world.content.bag(*kind).nature == Nature::Long)
}
