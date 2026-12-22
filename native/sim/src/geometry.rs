//! Where lanes run in space. Only for drawing: lengths used by the rules are integers.
//!
//! x is east, z is south, y is up, one unit is one tile. A cell covers `x..x + 1`, `z..z + 1`.

use crate::grid::{Cell, Dir};
use crate::units::{CURVE, HALF, TILE};

/// Height of the upper floor above the lower one.
pub const STOREY: f32 = 2.6;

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

/// A part of the ground: x and z of two corners.
#[derive(Clone, Copy, Debug)]
pub struct Window {
    pub from: (f32, f32),
    pub to: (f32, f32),
}

impl Window {
    pub const EVERYTHING: Window = Window { from: (f32::MIN, f32::MIN), to: (f32::MAX, f32::MAX) };
    const NOTHING: Window = Window { from: (f32::MAX, f32::MAX), to: (f32::MIN, f32::MIN) };

    /// The ground that bags on these pieces can be on. The first one can still hang out behind.
    pub fn around<'a>(pieces: impl Iterator<Item = &'a Piece>) -> Self {
        let corners = pieces.flat_map(|piece| match piece.form {
            Form::Straight { from, to } => [from, to],
            Form::Arc { center, .. } => [center, center],
        });
        corners.fold(Self::NOTHING, |window, corner| Self {
            from: (window.from.0.min(corner.x - 1.0), window.from.1.min(corner.z - 1.0)),
            to: (window.to.0.max(corner.x + 1.0), window.to.1.max(corner.z + 1.0)),
        })
    }

    pub fn contains(self, at: Point) -> bool {
        at.x >= self.from.0 && at.x <= self.to.0 && at.z >= self.from.1 && at.z <= self.to.1
    }

    pub fn meets(self, other: Window) -> bool {
        self.from.0 <= other.to.0
            && self.to.0 >= other.from.0
            && self.from.1 <= other.to.1
            && self.to.1 >= other.from.1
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
    /// Turn around a corner of the tile, radius half a tile. It climbs by `rise` on the way.
    Arc {
        center: Point,
        start: f32,
        turn: f32,
        rise: f32,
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
            Form::Arc { center, start, turn, rise } => {
                let t = t.clamp(0.0, 1.0);
                let (sin, cos) = (start + turn * t).sin_cos();
                Point::new(center.x + cos * 0.5, center.y + rise * t, center.z + sin * 0.5)
            }
        }
    }
}

pub fn middle(cell: Cell) -> Point {
    let height = if cell.is_upstairs() { STOREY } else { 0.0 };
    Point::new(f32::from(cell.x) + 0.5, height, f32::from(cell.downstairs().y) + 0.5)
}

/// Middle of a side of a cell.
pub fn edge(cell: Cell, side: Dir) -> Point {
    let (dx, dz) = side.delta();
    let mid = middle(cell);
    Point::new(mid.x + f32::from(dx) * 0.5, mid.y, mid.z + f32::from(dz) * 0.5)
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
        mid.y,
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
    Piece { form: Form::Arc { center: corner, start, turn, rise: 0.0 }, length: CURVE }
}

/// Rounds of a slide from the upper floor to the lower one.
const ROUNDS: f32 = 2.0;

/// Slide around the corner in front of `cell` and to its right, down to the lower floor. It
/// starts and ends in the direction `dir`.
pub fn slide(cell: Cell, dir: Dir, length: i32) -> Piece {
    let front = edge(cell, dir);
    let (rx, rz) = dir.right().delta();
    let (rx, rz) = (f32::from(rx), f32::from(rz));
    let center = Point::new(front.x + rx * 0.5, front.y, front.z + rz * 0.5);
    let start = (-rz).atan2(-rx);
    let turn = ROUNDS * std::f32::consts::TAU;
    Piece { form: Form::Arc { center, start, turn, rise: -STOREY }, length }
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
    fn a_window_holds_every_point_of_its_pieces() {
        let cell = Cell::new(3, 5);
        let pieces = [
            across(cell, Dir::West),
            quarter(cell.step(Dir::East), Dir::West, Dir::South),
            slide(cell, Dir::North, TILE),
        ];
        let window = Window::around(pieces.iter());
        for piece in &pieces {
            for at in (0..=piece.length).step_by(50) {
                assert!(window.contains(piece.point(at)), "{piece:?} at {at}");
            }
        }
        let far = Window { from: (20.0, 0.0), to: (30.0, 9.0) };
        assert!(!window.meets(far) && window.meets(Window::EVERYTHING));
        assert!(!Window::NOTHING.meets(window));
    }

    #[test]
    fn a_slide_ends_below_its_start() {
        for dir in Dir::ALL {
            let cell = Cell::new(3, 5).other_floor();
            let piece = slide(cell, dir, TILE);
            assert!(close(piece.point(0), edge(cell, dir)), "{dir:?} start");
            assert!(close(piece.point(TILE), edge(cell.downstairs(), dir)), "{dir:?} end");
            let (a, b) = (piece.point(0), piece.point(10));
            let (dx, dz) = dir.delta();
            assert!((b.x - a.x) * f32::from(dx) + (b.z - a.z) * f32::from(dz) > 0.0, "{dir:?}");
        }
    }

    #[test]
    fn straight_pieces_run_on_past_their_ends() {
        let piece = across(Cell::new(0, 0), Dir::West);
        assert!(close(piece.point(TILE / 2), middle(Cell::new(0, 0))));
        assert!(close(piece.point(-TILE), Point::new(-1.0, 0.0, 0.5)));
    }
}
