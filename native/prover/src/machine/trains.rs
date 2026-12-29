//! A box machine at every gate, and in front of the door a train of boxes that waits for it.
//!
//! ```text
//!   gate
//!    ^
//!    | +--+
//!    | |  |
//!    +-+  machine
//!           ^
//!   ========+======  main belts, everything loose
//! ```

use sim::grid::{Cell, Dir};
use sim::part::{PartKind, PartSpec};

use super::{Pier, Plan};

/// Rows between which a train turns that waits as a whole, and the last one of a short train.
const TURNS: (i16, i16) = (2, 9);
/// Columns from the gate to where such a train comes in.
const IN: i16 = 2;
/// Fields of a machine, and of a station for carts.
const MACHINE: i16 = 3;
const STATION: i16 = 2;

/// What lies between the main belts and a gate.
#[derive(Clone, Copy)]
pub(super) struct Train {
    /// A machine at every gate and room for the boxes of a whole plane. Otherwise boxes come from the halls,
    /// and only the first of them wait here.
    packs: bool,
    /// Row of the first main belt.
    pub(super) trunks: i16,
}

impl Train {
    pub(super) fn way_in(self) -> i16 {
        if self.packs { IN } else { 0 }
    }
}

impl Plan<'_> {
    /// The first and the last row of a road through the ground below this column.
    fn road_at(&self, x: i16) -> Option<(i16, i16)> {
        let roads = self.world.content.airport.tunnels.iter().flat_map(|area| area.cells());
        let rows: Vec<i16> = roads.filter(|cell| cell.x == x).map(|cell| cell.y).collect();
        Some((*rows.iter().min()?, *rows.iter().max()?))
    }

    /// The main belts run south of a road if there is one: boxes are lighter to carry over it than bags.
    pub(super) fn train_for(&self, pier: &Pier, packs: bool) -> Train {
        let road = pier.gates.first().and_then(|(_, x)| self.road_at(*x));
        let clear = road.map_or(TURNS.1, |(_, last)| last + STATION);
        // Pillars stand right below the machines, or below where they would be. South of a road the yards of
        // the halls need the ground.
        let machine = if packs || road.is_none() { MACHINE } else { 0 };
        Train { packs, trunks: clear + machine + 2 }
    }

    /// From the main belts to the gate in column `x`.
    pub(super) fn train(&mut self, x: i16, train: Train) {
        let from = x + train.way_in();
        let mut at = Cell::new(from, train.trunks - 2);
        self.canvas.lay(self.belt, &[(from, train.trunks - 1), (from, at.y)]);
        if train.packs {
            self.canvas.put(PartSpec::new(PartKind::BoxMachine, at, Dir::North));
            at = at.offset(Dir::North, MACHINE);
        }
        if let Some((first, _)) = self.road_at(x) {
            let to = Cell::new(from, first - 1);
            self.fly(at, Dir::North, to);
            at = to.offset(Dir::North, STATION);
        }
        let (top, bottom) = TURNS;
        if train.packs {
            let turns = [(from, top), (x + 1, top), (x + 1, bottom), (x, bottom)];
            self.canvas.lay(self.belt, &[&[(from, at.y)], &turns[..], &[(x, 0)]].concat());
        } else {
            self.canvas.lay(self.belt, &[(x, at.y), (x, 0)]);
        }
    }
}
