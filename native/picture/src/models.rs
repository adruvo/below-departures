//! Which model stands where: one group of instances per model, ready for a MultiMesh.

use std::collections::HashMap;

use crate::geometry::middle;
use sim::grid::{Cell, Dir};
use sim::layout::Layout;
use sim::part::{
    IN_BACK, IN_LEFT, IN_RIGHT, OUT_FRONT, OUT_LEFT, OUT_RIGHT, PartKind, PartSpec, SLOTS,
};
use sim::shape::{BeltShape, belt_shape};
use sim::world::World;

/// Transform (12) and custom data (4).
pub const FLOATS: usize = 16;

/// Models of one belt speed: straight, left, right and the merges of 3, 5, 6 and 7.
const BELT_MODELS: usize = 7;
const MACHINES: [&str; 36] = [
    "crossing",
    "crossing_mirrored",
    "splitter",
    "reader",
    "diverter",
    "diverter_mirrored",
    "scanner",
    "scanner_mirrored",
    "second_look",
    "store",
    "sorter_track_straight",
    "sorter_track_left",
    "sorter_track_right",
    "sorter_exit",
    "sorter_exit_mirrored",
    "lost_found",
    "lift_up",
    "lift_down",
    "spiral",
    "chute",
    "source",
    "tower",
    "cart_start",
    "cart_end",
    "big_scanner",
    "goods_lift_up",
    "goods_lift_down",
    "hatch",
    "big_scanner_mirrored",
    "diverter_watching",
    "diverter_watching_mirrored",
    "sorter_exit_watching",
    "sorter_exit_watching_mirrored",
    "hold_bar",
    "foil_wrapper",
    "box_machine",
];
const CAP: usize = BELT_MODELS * 3 + MACHINES.len();

#[derive(Clone, Debug, Default)]
pub struct Group {
    pub buffer: Vec<f32>,
    /// Cell of each instance.
    pub cells: Vec<Cell>,
    /// Instances on each square of the floor, in their order. Only `build` fills it.
    pub chunks: Vec<usize>,
}

/// Side of a square that is drawn, or left out, as a whole. No square lies on both floors.
const CHUNK: i16 = 32;

impl Group {
    /// Puts instances of the same square next to each other.
    fn split(&mut self) {
        let square = |cell: &Cell| (cell.y / CHUNK, cell.x / CHUNK);
        let mut order: Vec<usize> = (0..self.cells.len()).collect();
        order.sort_by_key(|index| square(&self.cells[*index]));
        let floats = self.buffer.as_chunks::<FLOATS>().0;
        self.buffer = order.iter().flat_map(|index| floats[*index]).collect();
        self.cells = order.iter().map(|index| self.cells[*index]).collect();
        self.chunks =
            self.cells.chunk_by(|a, b| square(a) == square(b)).map(<[Cell]>::len).collect();
    }
}

pub fn names() -> Vec<String> {
    let mut names = Vec::new();
    for speed in ["belt", "fast_belt", "express_belt"] {
        for shape in ["straight", "left", "right", "merge3", "merge5", "merge6", "merge7"] {
            names.push(format!("{speed}_{shape}"));
        }
    }
    names.extend(MACHINES.map(String::from));
    names.push("cap".to_owned());
    names
}

pub fn build(world: &World) -> Vec<Group> {
    let bends: HashMap<Cell, Dir> = world
        .network
        .rings
        .iter()
        .flat_map(|ring| &ring.tiles)
        .map(|tile| (tile.cell, tile.from))
        .collect();
    let mut groups = vec![Group::default(); CAP + 1];
    for (_, part) in world.layout.iter() {
        add(&mut groups, &world.layout, &part.spec, &part.lines, bends.get(&part.spec.cell));
        let is_aside = part.node.sees_jam() && part.spec.is_watching();
        if is_aside || (part.spec.kind == PartKind::HoldBar && part.node.is_open()) {
            point_aside(&mut groups[BELT_MODELS * 3 + machine(&part.spec, None)]);
        }
    }
    groups.iter_mut().for_each(Group::split);
    groups
}

/// Parts that are only planned, shown as they would look between their neighbours.
pub fn preview(world: &World, specs: &[PartSpec]) -> Vec<Group> {
    let mut layout = world.layout.clone();
    let mut fits = Vec::new();
    for spec in specs {
        let cells: Vec<Cell> = spec.cells().collect();
        let fixed = |cell: &Cell| layout.kind_at(*cell).is_some_and(PartKind::is_fixed);
        if cells.iter().any(|cell| layout.index(*cell).is_none() || fixed(cell)) {
            continue;
        }
        for cell in cells {
            if let Some(id) = layout.at(cell) {
                layout.remove(id);
            }
        }
        layout.place(spec.clone());
        fits.push(spec);
    }
    let bends = planned_bends(specs);
    let mut groups = vec![Group::default(); CAP + 1];
    for spec in fits {
        add(&mut groups, &layout, spec, &[sim::line::NO_LINE; SLOTS], bends.get(&spec.cell));
    }
    groups
}

/// Where track that is not a ring yet comes from: the planned tile that points at it.
fn planned_bends(specs: &[PartSpec]) -> HashMap<Cell, Dir> {
    let tracks = specs.iter().filter(|spec| spec.kind.is_track());
    tracks.map(|spec| (spec.cell.step(spec.dir), spec.dir.back())).collect()
}

fn add(
    groups: &mut [Group],
    layout: &Layout,
    spec: &PartSpec,
    lines: &[u32; SLOTS],
    bend: Option<&Dir>,
) {
    let model = if spec.kind.is_belt() {
        let shape = match belt_shape(layout, spec) {
            BeltShape::Straight => 0,
            BeltShape::CurveLeft => 1,
            BeltShape::CurveRight => 2,
            BeltShape::Merge(sides) => match sides {
                0b011 => 3,
                0b101 => 4,
                0b110 => 5,
                _ => 6,
            },
        };
        spec.kind as usize * BELT_MODELS + shape
    } else {
        BELT_MODELS * 3 + machine(spec, bend)
    };
    let line = |slot: usize| lines[slot] as i32 as f32;
    let side = spec.exit_side().0;
    // What the lanes 0 to 3 of the model are. Machines with a moving piece or a lamp use the
    // third value for the time of their last event, which the view fills in.
    let lanes = match spec.kind {
        kind if kind.is_belt() => [line(IN_BACK), line(IN_LEFT), line(IN_RIGHT), line(OUT_FRONT)],
        PartKind::Crossing => {
            let second = if spec.mirror { IN_RIGHT } else { IN_LEFT };
            [line(IN_BACK), line(second), line(side), line(OUT_FRONT)]
        }
        PartKind::Splitter => [line(IN_BACK), line(OUT_LEFT), line(OUT_RIGHT), line(OUT_FRONT)],
        _ => [line(IN_BACK), line(side), NEVER, line(OUT_FRONT)],
    };
    push(&mut groups[model], spec, lanes);
    let ends = spec.kind.is_belt() && layout.taker(spec.exits()[0]).is_none();
    if ends {
        push(&mut groups[CAP], spec, [-1.0; 4]);
    }
}

/// The pointer of a sign that sees a full way ahead and an open hold bar turn by this share of a line
/// number, see `VANE` in machine.gdshaderinc.
const ASIDE: f32 = 0.75;

/// For the part that was added last.
fn point_aside(group: &mut Group) {
    let first_lane = group.buffer.len() - (FLOATS - 12);
    group.buffer[first_lane] = group.buffer[first_lane].max(0.0) + ASIDE;
}

/// Time of an event that has not happened.
const NEVER: f32 = -1000.0;

fn machine(spec: &PartSpec, bend: Option<&Dir>) -> usize {
    let mirrored = usize::from(spec.mirror);
    match spec.kind {
        PartKind::Diverter if spec.is_watching() => 29 + mirrored,
        PartKind::SorterExit if spec.is_watching() => 31 + mirrored,
        PartKind::Splitter => 2,
        PartKind::Reader => 3,
        PartKind::Diverter => 4 + mirrored,
        PartKind::Scanner => 6 + mirrored,
        PartKind::SecondLook => 8,
        PartKind::Store => 9,
        PartKind::SorterTrack => match bend {
            Some(from) if *from == spec.dir.left() => 11,
            Some(from) if *from == spec.dir.right() => 12,
            _ => 10,
        },
        PartKind::SorterExit => 13 + mirrored,
        PartKind::LostFound => 15,
        PartKind::Lift => 16 + usize::from(spec.cell.is_upstairs()),
        PartKind::Spiral => 18,
        PartKind::Chute => 19,
        PartKind::Source => 20,
        PartKind::Tower => 21,
        PartKind::CartStart => 22,
        PartKind::CartEnd => 23,
        PartKind::BigScanner => 24 + 4 * mirrored,
        PartKind::GoodsLift => 25 + usize::from(spec.cell.is_upstairs()),
        PartKind::Hatch => 27,
        PartKind::HoldBar => 33,
        PartKind::FoilWrapper => 34,
        PartKind::BoxMachine => 35,
        // Belts have their own models, only the crossing is left.
        PartKind::Crossing | PartKind::Belt | PartKind::FastBelt | PartKind::ExpressBelt => {
            mirrored
        }
    }
}

fn push(group: &mut Group, spec: &PartSpec, custom: [f32; 4]) {
    let at = middle(spec.cell);
    let (dx, dz) = spec.dir.delta();
    let (dx, dz) = (f32::from(dx), f32::from(dz));
    group.cells.push(spec.cell);
    group.buffer.extend_from_slice(&[
        dx, 0.0, -dz, at.x, //
        0.0, 1.0, 0.0, at.y, //
        dz, 0.0, dx, at.z, //
    ]);
    group.buffer.extend_from_slice(&custom);
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn every_model_has_its_own_name() {
        let mut names = names();
        assert_eq!(names.len(), CAP + 1);
        names.sort();
        names.dedup();
        assert_eq!(names.len(), CAP + 1);
    }

    #[test]
    fn mirrored_machines_use_the_mirrored_model() {
        for kind in PartKind::ALL {
            let spec = PartSpec::new(kind, Cell::new(1, 1), Dir::East);
            if kind.is_belt() {
                continue;
            }
            let plain = MACHINES[machine(&spec, None)];
            let mirrored = MACHINES[machine(&spec.clone().mirrored(true), None)];
            let has_sides = matches!(
                kind,
                PartKind::Crossing
                    | PartKind::Diverter
                    | PartKind::Scanner
                    | PartKind::BigScanner
                    | PartKind::SorterExit
            );
            assert_eq!(mirrored == format!("{plain}_mirrored"), has_sides, "{kind:?}");
        }
    }

    #[test]
    fn a_group_is_split_by_squares_and_loses_nothing() {
        let mut group = Group::default();
        for (x, y) in [(1, 1), (CHUNK + 8, 3), (2, 5), (1, CHUNK + 4), (CHUNK + 9, 9)] {
            push(
                &mut group,
                &PartSpec::new(PartKind::Belt, Cell::new(x, y), Dir::East),
                [x as f32; 4],
            );
        }
        group.split();
        assert_eq!(group.chunks, [2, 2, 1]);
        for (cell, floats) in group.cells.iter().zip(group.buffer.as_chunks::<FLOATS>().0) {
            assert_eq!(floats[3], f32::from(cell.x) + 0.5);
            assert_eq!(floats[12], f32::from(cell.x));
        }
    }

    #[test]
    fn instances_point_along_their_direction() {
        let mut group = Group::default();
        push(&mut group, &PartSpec::new(PartKind::Belt, Cell::new(2, 3), Dir::South), [0.0; 4]);
        let at = &group.buffer;
        // The model's x axis is the first column: straight south, which is +z.
        assert_eq!((at[0], at[4], at[8]), (0.0, 0.0, 1.0));
        assert_eq!((at[3], at[11]), (2.5, 3.5));
    }
}
