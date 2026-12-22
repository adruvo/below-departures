//! Turns a placed part into lanes, looking at its neighbours. This is where curves and merges
//! come from: a belt has no shape of its own.

use crate::geometry::{Form, Piece, Point, across, edge, half_in, half_out, quarter, slide};
use crate::grid::Dir;
use crate::layout::Layout;
use crate::part::{IN_BACK, IN_LEFT, IN_RIGHT, OUT_FRONT, PartId, PartKind, PartSpec, Port, Slot};
use crate::units::{HALF, TILE};

/// One lane of a part. Without an `entry` it starts at the middle of the part (its node),
/// without an `exit` it ends there.
#[derive(Clone, Debug)]
pub struct Lane {
    pub slot: Slot,
    pub pieces: Vec<Piece>,
    pub entry: Option<Port>,
    pub exit: Option<Port>,
}

impl Lane {
    fn new(slot: Slot, piece: Piece, entry: Option<Port>, exit: Option<Port>) -> Self {
        Self { slot, pieces: vec![piece], entry, exit }
    }

    pub fn length(&self) -> i32 {
        self.pieces.iter().map(|piece| piece.length).sum()
    }
}

/// How a belt tile looks, for the view.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum BeltShape {
    Straight,
    CurveLeft,
    CurveRight,
    /// Bits: 1 back, 2 left, 4 right.
    Merge(u8),
}

pub fn belt_shape(layout: &Layout, spec: &PartSpec) -> BeltShape {
    let mut used = 0;
    for port in spec.entries() {
        if layout.feeder(port).is_some() {
            used |= 1 << port.slot;
        }
    }
    match used {
        0 | 0b001 => BeltShape::Straight,
        0b010 => BeltShape::CurveLeft,
        0b100 => BeltShape::CurveRight,
        _ => BeltShape::Merge(used),
    }
}

pub fn lanes(layout: &Layout, id: PartId) -> Vec<Lane> {
    let spec = &layout.part(id).spec;
    match spec.kind {
        kind if kind.is_belt() => belt_lanes(layout, spec),
        PartKind::SorterTrack | PartKind::SorterExit => track_lanes(layout, spec),
        PartKind::Scanner | PartKind::BigScanner => scanner_lanes(layout, spec),
        PartKind::SecondLook => long_lanes(spec, TILE),
        PartKind::Tower => long_lanes(spec, 2 * TILE),
        PartKind::GoodsLift => goods_lift_lanes(spec),
        PartKind::CartStart => vec![Lane::new(
            IN_BACK,
            across(spec.cell, spec.dir.back()),
            Some(spec.entries()[0]),
            None,
        )],
        PartKind::CartEnd => vec![Lane::new(
            OUT_FRONT,
            across(spec.cell.step(spec.dir), spec.dir.back()),
            None,
            Some(spec.exits()[0]),
        )],
        PartKind::Store => store_lanes(spec),
        PartKind::Lift => lift_lanes(spec),
        PartKind::Spiral => spiral_lanes(spec),
        PartKind::LostFound => vec![Lane::new(
            IN_BACK,
            Piece::straight(
                edge(spec.cell, spec.dir.back()),
                raised(edge(spec.cell, spec.dir), 0.1),
                TILE,
            ),
            Some(spec.entries()[0]),
            None,
        )],
        PartKind::Chute => vec![Lane::new(
            IN_BACK,
            Piece::straight(
                edge(spec.cell, spec.dir.back()),
                raised(edge(spec.cell, spec.dir), 0.35),
                TILE,
            ),
            Some(spec.entries()[0]),
            None,
        )],
        PartKind::Source | PartKind::Hatch => vec![Lane::new(
            OUT_FRONT,
            Piece::straight(
                raised(edge(spec.cell, spec.dir.back()), 0.6),
                edge(spec.cell, spec.dir),
                TILE,
            ),
            None,
            Some(spec.exits()[0]),
        )],
        _ => node_lanes(layout, spec),
    }
}

fn raised(point: Point, height: f32) -> Point {
    Point { y: point.y + height, ..point }
}

/// What is left of the tile of a lift behind its cabin.
const DOORSTEP: i32 = 120;

/// Into the cabin on one floor, out of it on the other. The cabin itself is the node.
fn lift_lanes(spec: &PartSpec) -> Vec<Lane> {
    let (entry, front) = (spec.entries()[0], spec.exits()[0]);
    let door = |cell| across(cell, spec.dir.back()).point(TILE - DOORSTEP);
    let cabin = Piece::straight(edge(spec.cell, entry.side), door(spec.cell), TILE - DOORSTEP);
    let step = Piece::straight(door(front.cell), edge(front.cell, front.side), DOORSTEP);
    vec![
        Lane::new(IN_BACK, cabin, Some(entry), None),
        Lane::new(OUT_FRONT, step, None, Some(front)),
    ]
}

/// Onto the platform on one floor, off it on the other.
fn goods_lift_lanes(spec: &PartSpec) -> Vec<Lane> {
    let (entry, front) = (spec.entries()[0], spec.exits()[0]);
    vec![
        Lane::new(IN_BACK, across(entry.cell, entry.side), Some(entry), None),
        Lane::new(OUT_FRONT, across(front.cell, spec.dir.back()), None, Some(front)),
    ]
}

/// Length of the slide of a spiral. Shorter than it looks: bags are fast on it.
const SLIDE: i32 = 4 * TILE;

fn spiral_lanes(spec: &PartSpec) -> Vec<Lane> {
    let (entry, front) = (spec.entries()[0], spec.exits()[0]);
    let pieces = vec![
        across(spec.cell, entry.side),
        slide(spec.cell, spec.dir, SLIDE),
        half_in(front.cell, spec.dir.back()),
    ];
    vec![
        Lane { slot: IN_BACK, pieces, entry: Some(entry), exit: None },
        Lane::new(OUT_FRONT, half_out(front.cell, spec.dir), None, Some(front)),
    ]
}

fn belt_lanes(layout: &Layout, spec: &PartSpec) -> Vec<Lane> {
    let front = spec.exits()[0];
    let entries = spec.entries();
    let single = |slot: Slot| {
        let port = entries[slot];
        let piece = if slot == IN_BACK {
            across(spec.cell, port.side)
        } else {
            quarter(spec.cell, port.side, spec.dir)
        };
        vec![Lane::new(slot, piece, Some(port), Some(front))]
    };
    match belt_shape(layout, spec) {
        BeltShape::Straight => single(IN_BACK),
        BeltShape::CurveLeft => single(IN_LEFT),
        BeltShape::CurveRight => single(IN_RIGHT),
        BeltShape::Merge(used) => {
            let mut lanes: Vec<Lane> = entries
                .iter()
                .filter(|port| used & (1 << port.slot) != 0)
                .map(|port| Lane::new(port.slot, half_in(spec.cell, port.side), Some(*port), None))
                .collect();
            lanes.push(Lane::new(OUT_FRONT, half_out(spec.cell, spec.dir), None, Some(front)));
            lanes
        }
    }
}

/// One-tile machines with their work in the middle. Side exits exist only when something
/// takes the bags, so a diverter without a side belt lets everything pass.
fn node_lanes(layout: &Layout, spec: &PartSpec) -> Vec<Lane> {
    let mut lanes: Vec<Lane> = spec
        .entries()
        .into_iter()
        .map(|port| Lane::new(port.slot, half_in(spec.cell, port.side), Some(port), None))
        .collect();
    for port in spec.exits() {
        if port.slot == OUT_FRONT || layout.taker(port).is_some() {
            lanes.push(Lane::new(port.slot, half_out(spec.cell, port.side), None, Some(port)));
        }
    }
    lanes
}

fn track_lanes(layout: &Layout, spec: &PartSpec) -> Vec<Lane> {
    let mut lanes: Vec<Lane> = spec
        .entries()
        .into_iter()
        .filter(|port| layout.feeder(*port).is_some())
        .map(|port| Lane::new(port.slot, half_in(spec.cell, port.side), Some(port), None))
        .collect();
    for port in spec.exits() {
        if layout.taker(port).is_some() {
            lanes.push(Lane::new(port.slot, half_out(spec.cell, port.side), None, Some(port)));
        }
    }
    lanes
}

fn scanner_lanes(layout: &Layout, spec: &PartSpec) -> Vec<Lane> {
    let mut lanes = long_lanes(spec, TILE + HALF);
    let side = spec.exits()[1];
    if layout.taker(side).is_some() {
        lanes.push(Lane::new(side.slot, half_out(side.cell, side.side), None, Some(side)));
    }
    lanes
}

/// In to the middle of the part, and out of it again.
fn long_lanes(spec: &PartSpec, half: i32) -> Vec<Lane> {
    let (entry, front) = (spec.entries()[0], spec.exits()[0]);
    let (from, to) = (edge(entry.cell, entry.side), edge(front.cell, front.side));
    let center = Point::new((from.x + to.x) * 0.5, from.y, (from.z + to.z) * 0.5);
    vec![
        Lane::new(IN_BACK, Piece::straight(from, center, half), Some(entry), None),
        Lane::new(OUT_FRONT, Piece::straight(center, to, half), None, Some(front)),
    ]
}

/// The rack of an early store, as (tiles along, height, length of the leg that ends there).
/// Up a ramp, forward on the top floor, back on the middle one, forward on the ground.
const STORE_LEGS: [(f32, f32, i32); 7] = [
    (0.15, 0.0, 180),
    (1.0, 1.3, 1860),
    (4.5, 1.3, 4200),
    (4.5, 0.65, 780),
    (1.3, 0.65, 3840),
    (1.3, 0.0, 780),
    (4.5, 0.0, 3840),
];

fn store_lanes(spec: &PartSpec) -> Vec<Lane> {
    let (entry, front) = (spec.entries()[0], spec.exits()[0]);
    let start = edge(spec.cell, spec.dir.back());
    let (dx, dz) = spec.dir.delta();
    let mut from = start;
    let mut pieces = Vec::with_capacity(STORE_LEGS.len());
    for (along, height, length) in STORE_LEGS {
        let to = Point::new(
            start.x + f32::from(dx) * along,
            start.y + height,
            start.z + f32::from(dz) * along,
        );
        pieces.push(Piece::straight(from, to, length));
        from = to;
    }
    vec![
        Lane { slot: IN_BACK, pieces, entry: Some(entry), exit: None },
        Lane::new(OUT_FRONT, half_out(front.cell, spec.dir), None, Some(front)),
    ]
}

/// Middle of a sorter tile and the way a tray points there: from the side the ring comes in
/// to the side it goes out.
pub fn tray_pose(spec: &PartSpec, from: Dir) -> Piece {
    if from == spec.dir.back() {
        return across(spec.cell, from);
    }
    quarter(spec.cell, from, spec.dir)
}

/// Whether bags change direction inside this piece.
pub fn is_curve(piece: &Piece) -> bool {
    matches!(piece.form, Form::Arc { .. })
}
