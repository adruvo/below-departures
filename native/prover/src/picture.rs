//! Floor plans as text, for tools that explain a machine without a picture.

use std::collections::BTreeMap;

use sim::grid::{Cell, Dir};
use sim::part::{PartKind, PartSpec};
use sim::world::World;

/// The machine as it stands.
pub fn of(world: &World) -> String {
    let parts: Vec<PartSpec> = world.layout.iter().map(|(_, part)| part.spec.clone()).collect();
    draw(world, &parts)
}

/// One letter per field, the upper floor first.
pub fn draw(world: &World, place: &[PartSpec]) -> String {
    let mut signs: BTreeMap<Cell, char> = BTreeMap::new();
    for spec in place {
        let sign = sign(spec);
        signs.extend(spec.cells().map(|cell| (cell, sign)));
    }
    let (width, height) = world.layout.size();
    let row = |y: i16, is_upstairs: bool| -> String {
        let cell = |x: i16| {
            let below = Cell::new(x, y);
            let cell = if is_upstairs { below.other_floor() } else { below };
            let empty = if world.layout.is_usable(cell) { '.' } else { ' ' };
            signs.get(&cell).copied().unwrap_or(empty)
        };
        (0..width).map(cell).collect()
    };
    let floor = |is_upstairs: bool| (0..height).map(move |y| (y, is_upstairs));
    let floors = 0..world.content.airport.floors;
    let rows = floors.rev().flat_map(|above| floor(above > 0));
    rows.map(|(y, is_upstairs)| row(y, is_upstairs)).collect::<Vec<_>>().join("\n")
}

fn sign(spec: &PartSpec) -> char {
    match spec.kind {
        kind if kind.is_belt() || kind.is_track() => match spec.dir {
            Dir::North => '^',
            Dir::East => '>',
            Dir::South => 'v',
            Dir::West => '<',
        },
        PartKind::Crossing => '+',
        PartKind::Splitter => 'Y',
        PartKind::Reader => 'R',
        PartKind::Diverter => 'D',
        PartKind::Scanner | PartKind::BigScanner => 'S',
        PartKind::SecondLook => '2',
        PartKind::Store => '#',
        PartKind::Tower => 'T',
        PartKind::LostFound => 'L',
        PartKind::CartStart => 'C',
        PartKind::CartEnd => 'c',
        PartKind::Source => 'H',
        PartKind::Hatch => 'h',
        PartKind::Chute => 'G',
        PartKind::SorterTrack => 'o',
        PartKind::SorterExit => 'x',
        PartKind::HoldBar => '|',
        PartKind::FoilWrapper => 'W',
        PartKind::BoxMachine => 'B',
        _ => '?',
    }
}
