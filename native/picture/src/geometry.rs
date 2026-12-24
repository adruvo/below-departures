//! Points in space for what the rules keep in whole units.
//!
//! x is east, z is south, y is up, one unit is one tile. A cell covers `x..x + 1`, `z..z + 1`.

use std::f32::consts::FRAC_PI_2;

use sim::geometry::{self, Bounds, Form, Piece, Spot};
use sim::grid::{Cell, Dir};
use sim::line::Line;
use sim::part::PartSpec;
use sim::units::TILE;

/// Height of the upper floor above the lower one.
pub const STOREY: f32 = tiles(geometry::STOREY);

const fn tiles(units: i32) -> f32 {
    units as f32 / TILE as f32
}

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

impl From<Spot> for Point {
    fn from(spot: Spot) -> Self {
        Self::new(tiles(spot.x), tiles(spot.y), tiles(spot.z))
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

    pub fn contains(self, at: Point) -> bool {
        at.x >= self.from.0 && at.x <= self.to.0 && at.z >= self.from.1 && at.z <= self.to.1
    }

    pub fn meets(self, bounds: Bounds) -> bool {
        self.from.0 <= tiles(bounds.to.0)
            && self.to.0 >= tiles(bounds.from.0)
            && self.from.1 <= tiles(bounds.to.1)
            && self.to.1 >= tiles(bounds.from.1)
    }
}

impl From<Point> for Spot {
    fn from(point: Point) -> Self {
        let units = |tiles: f32| (tiles * TILE as f32).round() as i32;
        Self { x: units(point.x), y: units(point.y), z: units(point.z) }
    }
}

/// Point at `at` units from the start of a piece. Runs on in a straight line outside of it.
pub fn point(piece: &Piece, at: i32) -> Point {
    let t = at as f32 / piece.length as f32;
    match piece.form {
        Form::Straight { from, to } => Point::from(from).towards(to.into(), t),
        Form::Arc { center, start, quarters, rise } => {
            let t = t.clamp(0.0, 1.0);
            let angle = (start.index() as f32 + quarters as f32 * t) * FRAC_PI_2;
            let (sin, cos) = angle.sin_cos();
            let center = Point::from(center);
            Point::new(center.x + cos * 0.5, center.y + tiles(rise) * t, center.z + sin * 0.5)
        }
    }
}

/// Point at `at` on a line, running on in a straight line before the start.
pub fn on_line(line: &Line, at: i32) -> Point {
    let index = line.pieces.partition_point(|(start, _)| *start <= at).max(1) - 1;
    let (start, piece) = &line.pieces[index];
    point(piece, at - start)
}

pub fn middle(cell: Cell) -> Point {
    geometry::middle(cell).into()
}

/// The way a tray takes over a sorter tile: from the side the ring comes in to the side it goes out.
pub fn tray_way(spec: &PartSpec, from: Dir) -> Piece {
    if from == spec.dir.back() {
        return geometry::across(spec.cell, from);
    }
    geometry::quarter(spec.cell, from, spec.dir)
}

#[cfg(test)]
mod tests {
    use sim::geometry::{across, edge, quarter, slide};
    use sim::units::CURVE;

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
                assert!(close(point(&piece, 0), edge(cell, from).into()), "{from:?} {to:?} start");
                assert!(close(point(&piece, CURVE), edge(cell, to).into()), "{from:?} {to:?} end");
            }
        }
    }

    #[test]
    fn the_bounds_of_a_line_hold_every_point_of_its_pieces() {
        let cell = Cell::new(3, 5);
        let pieces = [
            across(cell, Dir::West),
            quarter(cell.step(Dir::East), Dir::West, Dir::South),
            slide(cell, Dir::North, TILE),
        ];
        let bounds = Bounds::around(pieces.iter());
        let corner = |(x, z)| (tiles(x), tiles(z));
        let window = Window { from: corner(bounds.from), to: corner(bounds.to) };
        for piece in &pieces {
            for at in (0..=piece.length).step_by(50) {
                assert!(window.contains(point(piece, at)), "{piece:?} at {at}");
            }
        }
        let far = Window { from: (20.0, 0.0), to: (30.0, 9.0) };
        assert!(!far.meets(bounds) && Window::EVERYTHING.meets(bounds));
        assert!(!window.meets(Bounds::around([].iter())));
    }

    #[test]
    fn a_slide_ends_below_its_start() {
        for dir in Dir::ALL {
            let cell = Cell::new(3, 5).other_floor();
            let piece = slide(cell, dir, TILE);
            assert!(close(point(&piece, 0), edge(cell, dir).into()), "{dir:?} start");
            assert!(close(point(&piece, TILE), edge(cell.downstairs(), dir).into()), "{dir:?} end");
            let (a, b) = (point(&piece, 0), point(&piece, 10));
            let (dx, dz) = dir.delta();
            assert!((b.x - a.x) * f32::from(dx) + (b.z - a.z) * f32::from(dz) > 0.0, "{dir:?}");
        }
    }

    #[test]
    fn straight_pieces_run_on_past_their_ends() {
        let piece = across(Cell::new(0, 0), Dir::West);
        assert!(close(point(&piece, TILE / 2), middle(Cell::new(0, 0))));
        assert!(close(point(&piece, -TILE), Point::new(-1.0, 0.0, 0.5)));
    }
}
