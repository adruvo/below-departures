//! What to draw after a tick, as buffers a MultiMesh takes without another look.
//!
//! Each instance has its transform now and the way back to where it was one snapshot ago. The
//! shader moves along that way, so the picture is smooth at any frame rate.

use crate::batch::Batch;
use crate::geometry::{Point, STOREY, Window, on_line, point, tray_way};
use sim::bag::{BagId, BagKind, Nature, Screening};
use sim::line::{Line, LineEnd, NO_LINE};
use sim::node::{LIFT_TICKS, PATIENCE_TICKS};
use sim::part::PartKind;
use sim::ring::{Ring, TRAY_TICKS};
use sim::units::{TICKS_PER_SECOND, TILE};
use sim::world::World;

pub use ribbon::Ribbon;

mod inside;
mod ribbon;

/// Bags stand this high on a tray.
const TRAY_HEIGHT: f32 = 0.1;

/// Bits in the alpha channel of the color, above the symbol in the lowest 32 values.
pub const FLAG_READ: u32 = 32;
pub const FLAG_PRIORITY: u32 = 64;
pub const FLAG_LATE: u32 = 128;
pub const FLAG_SUSPICIOUS: u32 = 256;
/// Above the flags: which of the eight coats the bag has. Its owner chose it, it means nothing.
pub const COAT: u32 = 512;
const COATS: u32 = 8;
/// The red one in `COATS` of bag.gdshaderinc.
const TEAM_COAT: u32 = 2;
/// The door of its plane closes soon. [`FLAG_LATE`] says that it cannot get there in time.
pub const FLAG_HURRY: u32 = COAT * COATS;
/// Something is wrong with the bag itself: broken, torn or fed up.
pub const FLAG_TROUBLE: u32 = FLAG_HURRY * 2;
/// On a high shelf of the lower floor: it does not belong to the deck beside it.
pub const FLAG_SHELF: u32 = FLAG_TROUBLE * 2;
/// Wrapped, nothing breaks it any more.
/// Everything that rides on belts looks like one of these: a kind of bag, or a box around some.
pub const BOX_SHAPE: usize = BagKind::ALL.len();
const SHAPES: usize = BOX_SHAPE + 1;
pub const FLAG_FOIL: u32 = FLAG_SHELF * 2;
/// Numbers per line in [`Snapshot::belts`].
pub const BELT_VALUES: usize = 3;
const HURRY_TICKS: u32 = 15 * TICKS_PER_SECOND;

/// Neighbours on a belt differ, and the same bag keeps its coat.
pub fn coat(serial: u32) -> u32 {
    (serial.wrapping_mul(5) >> 1) % COATS
}

/// Threads that share the lines of a big airport, and from how many bags on they are quicker.
const HANDS: usize = 6;
const WORTH_SHARING: usize = 6000;

type Color = [f32; 3];

/// The blank tag of a bag that nobody has read yet.
const BLANK: Color = [0.5, 0.5, 0.48];

/// Color and symbol per flight, chosen by the view.
#[derive(Clone, Debug, Default)]
pub struct Look {
    pub flights: Vec<(Color, u8)>,
}

#[derive(Clone, Copy, Debug, Default)]
struct Pose {
    at: Point,
    /// Unit vector along the bag.
    dir: Point,
}

#[derive(Clone, Copy, Debug)]
struct Seen {
    serial: u32,
    /// Number of the snapshot. An older position is no way to glide from.
    beat: u32,
    pose: Pose,
}

#[derive(Clone, Debug, Default)]
pub struct Snapshot {
    /// Per bag kind.
    pub bags: [Batch; SHAPES],
    pub trays: Batch,
    /// Bags with a ribbon. They are not among the others: each has a look of its own.
    pub ribbons: Vec<Ribbon>,
    /// Express carts on their rails.
    pub carts: Batch,
    /// Per cart on its way: x and y of the station it left, and how much of the way is behind it now
    /// and was at the last snapshot, 0 to 1.
    pub riders: Vec<f32>,
    /// [`BELT_VALUES`] per line id: how far its belt ran at the last snapshot and now, in tiles,
    /// and how badly it is jammed, 0 to 1.
    pub belts: Vec<f32>,
    /// Per bag id.
    seen: Vec<Option<Seen>>,
    beat: u32,
    /// Rounds of the next picture are done, and the last one is not.
    is_unfinished: bool,
    hands: [Hand; HANDS],
}

/// What one thread works out: the bags of some lines, and where it saw them.
#[derive(Clone, Debug, Default)]
struct Hand {
    bags: [Batch; SHAPES],
    trays: Batch,
    ribbons: Vec<Ribbon>,
    seen: Vec<(BagId, Seen)>,
}

/// Everything a thread may look at.
#[derive(Clone, Copy)]
struct Scene<'a> {
    world: &'a World,
    look: &'a Look,
    window: Window,
    seen: &'a [Option<Seen>],
    beat: u32,
}

impl Snapshot {
    /// Bags and trays outside of `window` are left out: working out where each bag of a big
    /// airport is takes longer than the rules do. The result does not depend on the threads.
    pub fn build(&mut self, world: &World, look: &Look, window: Window) {
        self.build_round(world, look, window, 0, 1);
    }

    /// The same work in several rounds, so that no frame has to do all of it: `round` counts from 0
    /// to `rounds` - 1. The world and the window stay as they are until the last one, which puts the new
    /// picture in the place of the old. Round 0 forgets a picture that was never finished.
    pub fn build_round(
        &mut self,
        world: &World,
        look: &Look,
        window: Window,
        round: usize,
        rounds: usize,
    ) {
        if round == 0 {
            if !self.is_unfinished {
                self.beat = self.beat.wrapping_add(1);
            }
            self.is_unfinished = true;
            self.hands.iter_mut().for_each(Hand::clear);
        }
        // In every round: a picture that was cut, or a day that went on meanwhile, looks wrong for
        // a moment. It must not stop the airport.
        self.seen.resize(world.bags.capacity(), None);
        let scene = Scene { world, look, window, seen: &self.seen, beat: self.beat };
        let lines: Vec<&Line> = world
            .network
            .iter()
            .map(|(_, line)| line)
            .filter(|line| window.meets(line.bounds))
            .collect();
        let lines = &lines[lines.len() * round / rounds..lines.len() * (round + 1) / rounds];
        let bags: usize = lines.iter().map(|line| line.items().len()).sum();
        let count = if bags < WORTH_SHARING { 1 } else { HANDS };
        let (first, others) = self.hands[..count].split_first_mut().expect("at least one hand");
        let mut shares = lines.chunks(lines.len().div_ceil(count).max(1));
        let own = shares.next().unwrap_or_default();
        std::thread::scope(|scope| {
            for (hand, share) in others.iter_mut().zip(shares) {
                scope.spawn(move || hand.add_lines(scene, share));
            }
            first.add_lines(scene, own);
        });
        if round + 1 < rounds {
            return;
        }
        self.is_unfinished = false;
        for ring in &world.network.rings {
            first.add_ring(scene, ring);
        }
        for id in &world.network.keepers {
            first.add_inside(scene, world.layout.part(*id));
        }
        self.join();
        self.add_carts(world);
        self.add_belts(world);
    }

    /// Forgets old positions: the next snapshot shows everything standing where it is.
    pub fn cut(&mut self) {
        self.seen.clear();
        self.belts.clear();
    }

    fn join(&mut self) {
        self.bags.iter_mut().for_each(Batch::clear);
        self.trays.clear();
        self.ribbons.clear();
        for hand in &mut self.hands {
            self.ribbons.append(&mut hand.ribbons);
            for (all, some) in self.bags.iter_mut().zip(&mut hand.bags) {
                all.append(some);
            }
            self.trays.append(&mut hand.trays);
            for (id, seen) in hand.seen.drain(..) {
                self.seen[id as usize] = Some(seen);
            }
        }
        self.bags.iter_mut().for_each(Batch::close);
        self.trays.close();
    }

    fn add_belts(&mut self, world: &World) {
        let count = world.network.capacity();
        self.belts.resize(count * BELT_VALUES, 0.0);
        for (id, line) in world.network.iter() {
            let at = id as usize * BELT_VALUES;
            // The pattern repeats every tile; wrapping at 64 keeps the numbers small.
            let now = (line.travel % i64::from(64 * TILE)) as f32 / TILE as f32;
            let was = self.belts[at + 1];
            self.belts[at] = if was <= now && now - was < 8.0 { was } else { now };
            self.belts[at + 1] = now;
            self.belts[at + 2] = line.jam_permille() as f32 / 1000.0;
        }
    }
}

impl Hand {
    fn clear(&mut self) {
        self.bags.iter_mut().for_each(Batch::clear);
        self.trays.clear();
        self.ribbons.clear();
        self.seen.clear();
    }

    fn add_lines(&mut self, scene: Scene, lines: &[&Line]) {
        for line in lines {
            self.add_line(scene, line);
        }
    }

    fn add_line(&mut self, scene: Scene, line: &Line) {
        let world = scene.world;
        let start = on_line(line, 0);
        // Whoever comes out of a lift has left everything on the other floor behind.
        let before = world.network.get(line.from).filter(|before| {
            line.from != NO_LINE
                && (on_line(before, before.length).y - start.y).abs() < STOREY / 2.0
        });
        let mut lifted = lifted(world, line);
        // Bags come front to rear, so the piece they are on only moves towards the start.
        let mut piece = line.pieces.len() - 1;
        for (item, front) in line.fronts() {
            let rear = front - item.length;
            let rise = std::mem::take(&mut lifted);
            while piece > 0 && line.pieces[piece].0 > front {
                piece -= 1;
            }
            let (start, form) = &line.pieces[piece];
            let head = point(form, front - start);
            if !scene.window.contains(head) {
                continue;
            }
            let tail = if rear >= *start {
                point(form, rear - start)
            } else if rear >= 0 {
                on_line(line, rear)
            } else {
                before.map_or_else(
                    || on_line(line, rear),
                    |before| on_line(before, before.length + rear),
                )
            };
            let mut pose = between(head, tail);
            pose.at.y += rise;
            self.add_bag(scene, item.bag, pose);
        }
    }

    fn add_ring(&mut self, scene: Scene, ring: &Ring) {
        let world = scene.world;
        let since = (world.clock + TRAY_TICKS - 1) % TRAY_TICKS;
        let step = TILE / TRAY_TICKS as i32;
        let pose = |tile: usize, at: i32| {
            // Trays start in the middle of a tile and roll over into the next one.
            let (tile, at) =
                if at >= TILE { ((tile + 1) % ring.tiles.len(), at - TILE) } else { (tile, at) };
            let info = ring.tiles[tile];
            let piece = tray_way(&world.layout.part(info.part).spec, info.from);
            let at = at * piece.length / TILE;
            between(point(&piece, at + 60), point(&piece, at - 60))
        };
        for (tile, tray) in ring.trays.iter().enumerate() {
            let at = TILE / 2 + since as i32 * step;
            let now = pose(tile, at);
            if !scene.window.contains(now.at) {
                continue;
            }
            let was = if at >= step { pose(tile, at - step) } else { now };
            push(&mut self.trays, now, was, [1.0; 3], 0.0);
            if let Some(bag) = tray {
                let raised = Point { y: now.at.y + TRAY_HEIGHT, ..now.at };
                self.add_bag(scene, *bag, Pose { at: raised, ..now });
            }
        }
    }

    fn add_bag(&mut self, scene: Scene, id: BagId, now: Pose) {
        self.add_marked(scene, id, now, 0);
    }

    /// `mark` is one more flag than those the bag has by itself.
    fn add_marked(&mut self, scene: Scene, id: BagId, now: Pose, mark: u32) {
        let Scene { world, look, beat, .. } = scene;
        let bag = world.bags.get(id);
        let was = match &scene.seen[id as usize] {
            Some(seen) if seen.serial == bag.serial && seen.beat + 1 == beat => seen.pose,
            _ => now,
        };
        self.seen.push((id, Seen { serial: bag.serial, beat, pose: now }));
        if bag.marked {
            self.ribbons.push(Ribbon::of(bag, now.at, now.dir));
            return;
        }
        let (color, symbol) = if bag.read {
            look.flights.get(bag.flight as usize).copied().unwrap_or(([1.0; 3], 0))
        } else {
            (BLANK, 0)
        };
        let mut flags = u32::from(symbol) + mark;
        flags += if bag.read { FLAG_READ } else { 0 };
        flags += if bag.priority { FLAG_PRIORITY } else { 0 };
        let way = world.ticks_to_gate(bag.flight, now.at.into());
        let is_late = world.flights.is_lost_cause(bag.flight, way);
        flags += if is_late { FLAG_LATE } else { 0 };
        flags += if bag.screening == Screening::Suspicious { FLAG_SUSPICIOUS } else { 0 };
        flags += if bag.team { TEAM_COAT } else { coat(bag.serial) } * COAT;
        let hurry =
            world.flights.ticks_to_close(bag.flight).is_some_and(|ticks| ticks < HURRY_TICKS);
        flags += if hurry { FLAG_HURRY } else { 0 };
        let torn =
            bag.pushes > 0 && !bag.wrapped && world.content.bag(bag.kind).nature == Nature::Soft;
        let shivers = bag.cold > PATIENCE_TICKS / 2;
        flags += if bag.harm.is_some() || torn || shivers { FLAG_TROUBLE } else { 0 };
        flags += if bag.wrapped { FLAG_FOIL } else { 0 };
        let shape = if bag.is_box() { BOX_SHAPE } else { bag.kind.index() };
        push(&mut self.bags[shape], now, was, color, flags as f32);
    }
}

/// How far the first bag of a line is above it, or below: only a lift at its end changes that.
fn lifted(world: &World, line: &Line) -> f32 {
    let LineEnd::Node(part) = line.end else { return 0.0 };
    let part = world.layout.part(part);
    if part.spec.kind != PartKind::Lift {
        return 0.0;
    }
    let share = part.node.wait.min(LIFT_TICKS) as f32 / LIFT_TICKS as f32;
    if part.spec.cell.is_upstairs() { -STOREY * share } else { STOREY * share }
}

fn between(head: Point, tail: Point) -> Pose {
    let (dx, dy, dz) = (head.x - tail.x, head.y - tail.y, head.z - tail.z);
    let size = (dx * dx + dy * dy + dz * dz).sqrt().max(1e-4);
    Pose {
        at: Point::new((head.x + tail.x) * 0.5, (head.y + tail.y) * 0.5, (head.z + tail.z) * 0.5),
        dir: Point::new(dx / size, dy / size, dz / size),
    }
}

fn push(batch: &mut Batch, now: Pose, was: Pose, color: Color, alpha: f32) {
    let x = now.dir;
    let flat = (x.x * x.x + x.z * x.z).sqrt().max(1e-4);
    let z = Point::new(-x.z / flat, 0.0, x.x / flat);
    let y = Point::new(-z.z * x.y, z.z * x.x - z.x * x.z, z.x * x.y);
    // Turn from now back to then, the short way round.
    let cross = x.z * was.dir.x - x.x * was.dir.z;
    let dot = x.x * was.dir.x + x.z * was.dir.z;
    let turn = if cross.abs() < 1e-6 && dot > 0.0 { 0.0 } else { cross.atan2(dot) };
    batch.push(&[
        x.x,
        y.x,
        z.x,
        now.at.x, //
        x.y,
        y.y,
        z.y,
        now.at.y, //
        x.z,
        y.z,
        z.z,
        now.at.z, //
        color[0],
        color[1],
        color[2],
        alpha, //
        was.at.x - now.at.x,
        was.at.y - now.at.y,
        was.at.z - now.at.z,
        turn,
    ]);
}
