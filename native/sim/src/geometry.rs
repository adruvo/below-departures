//! Where lanes run, in whole units like everything the rules reckon with. How that looks in space is up to the
//! crate `picture`.
//!
//! x is east, z is south, y is up. A cell covers [`TILE`] units each way.

use crate::grid::{Cell, Dir};
use crate::units::{CURVE, HALF, TILE};

/// Height of the upper floor above the lower one.
pub const STOREY: i32 = 3120;

#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
pub struct Spot {
    pub x: i32,
    pub y: i32,
    pub z: i32,
}

impl Spot {
    pub fn towards(self, dir: Dir, units: i32) -> Self {
        let (dx, dz) = dir.delta();
        Self { x: self.x + i32::from(dx) * units, z: self.z + i32::from(dz) * units, ..self }
    }

    pub const fn raised(self, height: i32) -> Self {
        Self { y: self.y + height, ..self }
    }
}

/// A part of the ground: x and z of two corners.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Bounds {
    pub from: (i32, i32),
    pub to: (i32, i32),
}

impl Bounds {
    const NOTHING: Self = Self { from: (i32::MAX, i32::MAX), to: (i32::MIN, i32::MIN) };

    /// The ground that bags on these pieces can be on. The first one can still hang out behind.
    pub fn around<'a>(pieces: impl Iterator<Item = &'a Piece>) -> Self {
        let corners = pieces.flat_map(|piece| match piece.form {
            Form::Straight { from, to } => [from, to],
            Form::Arc { center, .. } => [center, center],
        });
        corners.fold(Self::NOTHING, |bounds, corner| Self {
            from: (bounds.from.0.min(corner.x - TILE), bounds.from.1.min(corner.z - TILE)),
            to: (bounds.to.0.max(corner.x + TILE), bounds.to.1.max(corner.z + TILE)),
        })
    }
}

/// One piece of a lane.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Piece {
    pub form: Form,
    pub length: i32,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Form {
    Straight {
        from: Spot,
        to: Spot,
    },
    /// Turn around a corner of the tile, radius half a tile. It climbs by `rise` on the way.
    Arc {
        center: Spot,
        /// Where it begins, seen from the center.
        start: Dir,
        /// Quarter turns to the right, less than nothing to the left.
        quarters: i32,
        rise: i32,
    },
}

impl Piece {
    pub const fn straight(from: Spot, to: Spot, length: i32) -> Self {
        Self { form: Form::Straight { from, to }, length }
    }

    /// Whether bags change direction in it.
    pub const fn is_curve(&self) -> bool {
        matches!(self.form, Form::Arc { .. })
    }
}

pub fn middle(cell: Cell) -> Spot {
    let height = if cell.is_upstairs() { STOREY } else { 0 };
    let below = cell.downstairs();
    Spot { x: i32::from(below.x) * TILE + HALF, y: height, z: i32::from(below.y) * TILE + HALF }
}

/// Middle of a side of a cell.
pub fn edge(cell: Cell, side: Dir) -> Spot {
    middle(cell).towards(side, HALF)
}

pub fn across(cell: Cell, from: Dir) -> Piece {
    Piece::straight(edge(cell, from), edge(cell, from.back()), TILE)
}

pub fn half_in(cell: Cell, from: Dir) -> Piece {
    Piece::straight(edge(cell, from), middle(cell), HALF)
}

pub fn half_out(cell: Cell, to: Dir) -> Piece {
    Piece::straight(middle(cell), edge(cell, to), HALF)
}

/// Quarter turn that enters at side `from` and leaves at side `to`.
pub fn quarter(cell: Cell, from: Dir, to: Dir) -> Piece {
    // Seen from the corner, the way in lies towards `to.back()` and the way out towards
    // `from.back()`.
    let start = to.back();
    let quarters = if start.right() == from.back() { 1 } else { -1 };
    let center = edge(cell, from).towards(to, HALF);
    Piece { form: Form::Arc { center, start, quarters, rise: 0 }, length: CURVE }
}

/// Quarter turns of a slide from the upper floor to the lower one.
const SLIDE_QUARTERS: i32 = 8;

/// Slide around the corner in front of `cell` and to its right, down to the lower floor. It
/// starts and ends in the direction `dir`.
pub fn slide(cell: Cell, dir: Dir, length: i32) -> Piece {
    let center = edge(cell, dir).towards(dir.right(), HALF);
    let form = Form::Arc { center, start: dir.left(), quarters: SLIDE_QUARTERS, rise: -STOREY };
    Piece { form, length }
}
