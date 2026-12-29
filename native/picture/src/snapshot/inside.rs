//! Bags that are on no belt: on the shelves of a tower, in a cart, on a platform.

use super::{FLAG_SHELF, Hand, Pose, Scene, Snapshot, push};
use crate::geometry::{Point, STOREY, middle};
use sim::flow::keep::trip_ticks;
use sim::layout::Part;
use sim::node::GOODS_TICKS;
use sim::part::{PartKind, PartSpec};
use sim::world::World;

/// Shelves of a tower as in `tower` of art/blender/machines.py: rows across, columns along,
/// levels. The lowest level fills up first.
const ROWS: [f32; 4] = [0.95, 1.5, 2.7, 3.25];
const COLUMNS: usize = 5;
const FIRST_COLUMN: f32 = 0.1;
const COLUMN: f32 = 0.7;
const FIRST_LEVEL: f32 = -0.05;
const LEVEL: f32 = 0.6;
/// A cart travels this high above the belts, and comes down over this share of its way.
const CRUISE: f32 = 2.0;
const DESCENT: f32 = 0.16;
/// Bags in a basket: two rows.
const SEAT: f32 = 0.44;
const AISLE: f32 = 0.24;
/// Bags in the open box of a box machine: columns along, the first of them, how far to the right, and layers.
const PACKED: usize = 4;
const PACKED_FROM: f32 = 0.1;
const PACKED_STEP: f32 = 0.6;
const PACKED_RIGHT: f32 = 1.0;
const LAYER: f32 = 0.3;
/// Bags on a platform, one behind the other.
const PLACE: f32 = 0.46;

impl Hand {
    pub(super) fn add_inside(&mut self, scene: Scene, part: &Part) {
        let spec = &part.spec;
        if !scene.window.contains(middle(spec.cell)) && !spec.kind.is_station() {
            return;
        }
        let platform_cart = at_platform(spec);
        for stowed in &part.node.stock {
            let slot = usize::from(stowed.slot);
            let pose = match spec.kind {
                PartKind::Tower => shelf(spec, slot),
                PartKind::GoodsLift => platform(spec, slot, part.node.away),
                PartKind::BoxMachine if part.node.away > 0 => way_out(spec),
                PartKind::BoxMachine => packed(spec, slot),
                _ => seat(platform_cart, slot),
            };
            let is_shelf = spec.kind == PartKind::Tower && !spec.cell.is_upstairs();
            self.add_marked(scene, stowed.bag, pose, if is_shelf { FLAG_SHELF } else { 0 });
        }
        let Some(way) = Way::of(spec) else { return };
        for cart in &part.node.carts {
            let pose = way.pose(cart.gone);
            for stowed in &cart.load {
                self.add_bag(scene, stowed.bag, seat(pose, usize::from(stowed.slot)));
            }
        }
    }
}

impl Snapshot {
    /// The carts themselves, seen or not: there are few.
    pub(super) fn add_carts(&mut self, world: &World) {
        self.carts.clear();
        self.riders.clear();
        for id in &world.network.keepers {
            let part = world.layout.part(*id);
            let is_there = match part.spec.kind {
                PartKind::CartStart => part.node.away == 0,
                PartKind::CartEnd => !part.node.stock.is_empty(),
                _ => continue,
            };
            if is_there {
                let pose = at_platform(&part.spec);
                push(&mut self.carts, pose, pose, [1.0; 3], 0.0);
            }
            let Some(way) = Way::of(&part.spec) else { continue };
            for cart in &part.node.carts {
                let (now, was) = (way.pose(cart.gone), way.pose(cart.gone.saturating_sub(1)));
                push(&mut self.carts, now, was, [1.0; 3], 0.0);
                let (x, y) = (f32::from(part.spec.cell.x), f32::from(part.spec.cell.y));
                let share = [cart.gone, cart.gone.saturating_sub(1)].map(|gone| way.share(gone));
                self.riders.extend([x, y, share[0], share[1]]);
            }
        }
        self.carts.close();
    }
}

/// Over the platform of a station, which is at the far end of the start and at the near end of the
/// goal.
fn at_platform(spec: &PartSpec) -> Pose {
    let along = if spec.kind == PartKind::CartStart { 1.0 } else { 0.0 };
    let (dx, dz) = spec.dir.delta();
    let dir = Point::new(f32::from(dx), 0.0, f32::from(dz));
    Pose { at: local(spec, along, 0.0, 0.0), dir }
}

/// The straight way of a cart from its start to its goal.
struct Way {
    from: Point,
    to: Point,
    trip: f32,
}

impl Way {
    fn of(spec: &PartSpec) -> Option<Self> {
        let goal = spec.partner().filter(|_| spec.kind == PartKind::CartStart)?;
        let trip = trip_ticks(spec.cell, goal) as f32;
        Some(Self { from: local(spec, 1.0, 0.0, 0.0), to: middle(goal), trip })
    }

    /// How much of its way is behind it `gone` ticks after it left. It speeds up and slows down.
    fn share(&self, gone: u32) -> f32 {
        let share = (gone as f32 / self.trip).min(1.0);
        share * share * (3.0 - 2.0 * share)
    }

    fn pose(&self, gone: u32) -> Pose {
        let share = (gone as f32 / self.trip).min(1.0);
        let eased = self.share(gone);
        let lift = (share.min(1.0 - share) / DESCENT).clamp(0.0, 1.0);
        let (dx, dz) = (self.to.x - self.from.x, self.to.z - self.from.z);
        let way = (dx * dx + dz * dz).sqrt().max(1e-4);
        Pose {
            at: Point::new(
                self.from.x + dx * eased,
                self.from.y + CRUISE * lift * lift * (3.0 - 2.0 * lift),
                self.from.z + dz * eased,
            ),
            dir: Point::new(dx / way, 0.0, dz / way),
        }
    }
}

fn seat(cart: Pose, slot: usize) -> Pose {
    let along = ((slot / 2 % COLUMNS) as f32 - 2.0) * SEAT;
    let across = if slot.is_multiple_of(2) { AISLE } else { -AISLE };
    let dir = cart.dir;
    let at = Point::new(
        cart.at.x + dir.x * along - dir.z * across,
        cart.at.y,
        cart.at.z + dir.z * along + dir.x * across,
    );
    Pose { at, dir: Point::new(-dir.z, 0.0, dir.x) }
}

/// A closed box waits on the belt, in the middle of its machine.
fn way_out(spec: &PartSpec) -> Pose {
    let (dx, dz) = spec.dir.delta();
    Pose { at: local(spec, 1.0, 0.0, 0.0), dir: Point::new(f32::from(dx), 0.0, f32::from(dz)) }
}

fn packed(spec: &PartSpec, slot: usize) -> Pose {
    let along = PACKED_FROM + (slot % PACKED) as f32 * PACKED_STEP;
    let at = local(spec, along, PACKED_RIGHT, (slot / PACKED) as f32 * LAYER);
    let (dx, dz) = spec.dir.right().delta();
    Pose { at, dir: Point::new(f32::from(dx), 0.0, f32::from(dz)) }
}

fn shelf(spec: &PartSpec, slot: usize) -> Pose {
    let row = ROWS[slot % ROWS.len()];
    let column = slot / ROWS.len() % COLUMNS;
    let level = slot / (ROWS.len() * COLUMNS);
    let at =
        local(spec, FIRST_COLUMN + column as f32 * COLUMN, row, FIRST_LEVEL + level as f32 * LEVEL);
    let (dx, dz) = spec.dir.right().delta();
    Pose { at, dir: Point::new(f32::from(dx), 0.0, f32::from(dz)) }
}

fn platform(spec: &PartSpec, slot: usize, away: u32) -> Pose {
    let share = if away <= GOODS_TICKS { away } else { (2 * GOODS_TICKS).saturating_sub(away) };
    let way = if spec.cell.is_upstairs() { -STOREY } else { STOREY };
    let height = way * share as f32 / GOODS_TICKS as f32;
    let at = local(spec, 1.2 - slot as f32 * PLACE, 0.0, height);
    let (dx, dz) = spec.dir.delta();
    Pose { at, dir: Point::new(f32::from(dx), 0.0, f32::from(dz)) }
}

/// A point of a part: along its direction, to its right, above its belt.
fn local(spec: &PartSpec, along: f32, right: f32, height: f32) -> Point {
    let base = middle(spec.cell);
    let (dx, dz) = spec.dir.delta();
    let (rx, rz) = spec.dir.right().delta();
    Point::new(
        base.x + f32::from(dx) * along + f32::from(rx) * right,
        base.y + height,
        base.z + f32::from(dz) * along + f32::from(rz) * right,
    )
}
