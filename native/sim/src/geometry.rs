//! Where lanes run in space. Only for drawing: lengths used by the rules are integers.
//!
//! x is east, z is south, y is up, one unit is one tile. A cell covers `x..x + 1`, `z..z + 1`.

use crate::grid::{Cell, Dir};
use crate::units::{CURVE, HALF, TILE};

#[derive(Clone, Copy, Debug, PartialEq, Default)]
pub struct Point {
    pub x: f32,
    pub y: f32,
    pub z: f32,
}

impl Point {
    pub const fn new(x: f32, y: f32, z: f32) -> Self {
        Self { x, y, z }
    }

    fn towards(self, to: Point, t: f32) -> Point {
        Point {
            x: self.x + (to.x - self.x) * t,
            y: self.y + (to.y - self.y) * t,
            z: self.z + (to.z - self.z) * t,
        }
    }
}

/// One piece of a lane.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Piece {
    pub form: Form,
    pub length: i32,
}

#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Form {
    Straight {
        from: Point,
        to: Point,
    },
    /// Quarter turn around a corner of the tile, radius half a tile.
    Quarter {
        center: Point,
        start: f32,
        turn: f32,
    },
}

impl Piece {
    pub const fn straight(from: Point, to: Point, length: i32) -> Self {
        Self { form: Form::Straight { from, to }, length }
    }

    /// Point at `at` units from the start. Runs on in a straight line outside the piece.
    pub fn point(&self, at: i32) -> Point {
        let t = at as f32 / self.length as f32;
        match self.form {
            Form::Straight { from, to } => from.towards(to, t),
            Form::Quarter { center, start, turn } => {
                let (sin, cos) = (start + turn * t.clamp(0.0, 1.0)).sin_cos();
                Point::new(center.x + cos * 0.5, center.y, center.z + sin * 0.5)
            }
        }
    }
}

pub fn middle(cell: Cell) -> Point {
    Point::new(f32::from(cell.x) + 0.5, 0.0, f32::from(cell.y) + 0.5)
}

/// Middle of a side of a cell.
pub fn edge(cell: Cell, side: Dir) -> Point {
    let (dx, dz) = side.delta();
    let mid = middle(cell);
    Point::new(mid.x + f32::from(dx) * 0.5, 0.0, mid.z + f32::from(dz) * 0.5)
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
    let mid = middle(cell);
    let (fx, fz) = from.delta();
    let (tx, tz) = to.delta();
    let corner = Point::new(
        mid.x + (f32::from(fx) + f32::from(tx)) * 0.5,
        0.0,
        mid.z + (f32::from(fz) + f32::from(tz)) * 0.5,
    );
    // Seen from the corner, the way in lies towards `to.back()` and the way out towards
    // `from.back()`.
    let start = f32::from(-tz).atan2(f32::from(-tx));
    let end = f32::from(-fz).atan2(f32::from(-fx));
    let mut turn = end - start;
    if turn > std::f32::consts::PI {
        turn -= std::f32::consts::TAU;
    } else if turn < -std::f32::consts::PI {
        turn += std::f32::consts::TAU;
    }
    Piece { form: Form::Quarter { center: corner, start, turn }, length: CURVE }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn close(a: Point, b: Point) -> bool {
        (a.x - b.x).abs() + (a.y - b.y).abs() + (a.z - b.z).abs() < 1e-4
    }

    #[test]
    fn quarters_join_the_sides_they_should() {
        let cell = Cell::new(3, 5);
        for from in Dir::ALL {
            for to in [from.left(), from.right()] {
                let piece = quarter(cell, from, to);
                assert!(close(piece.point(0), edge(cell, from)), "{from:?} {to:?} start");
                assert!(close(piece.point(CURVE), edge(cell, to)), "{from:?} {to:?} end");
            }
        }
    }

    #[test]
    fn straight_pieces_run_on_past_their_ends() {
        let piece = across(Cell::new(0, 0), Dir::West);
        assert!(close(piece.point(TILE / 2), middle(Cell::new(0, 0))));
        assert!(close(piece.point(-TILE), Point::new(-1.0, 0.0, 0.5)));
    }
}
