//! Turns gestures into parts: a drag becomes belts with the right directions, crossings and
//! diverters. Nothing here changes the airport; the result goes into an edit command.

use std::collections::BTreeSet;

use crate::grid::{Cell, Dir};
use crate::layout::Layout;
use crate::part::{Config, PartKind, PartSpec};
use crate::shape::{BeltShape, belt_shape};

/// Cells from `from` to `to` with one bend. `across_first` picks which leg comes first.
pub fn route(from: Cell, to: Cell, across_first: bool) -> Vec<Cell> {
    let corner = if across_first { Cell::new(to.x, from.y) } else { Cell::new(from.x, to.y) };
    let mut cells = vec![from];
    for goal in [corner, to] {
        let mut at = cells[cells.len() - 1];
        while at != goal {
            let dir = if at.x != goal.x {
                if goal.x > at.x { Dir::East } else { Dir::West }
            } else if goal.y > at.y {
                Dir::South
            } else {
                Dir::North
            };
            at = at.step(dir);
            cells.push(at);
        }
    }
    cells
}

/// Belts along `path`. `fallback` is the direction of a single tile.
///
/// - Crossing a belt at a right angle makes a crossing.
/// - Ending on something that takes bags connects to it and leaves it alone.
/// - Starting on the loose end of a belt continues it.
/// - Starting on the side of a running belt puts a diverter there.
/// - One-tile machines that already point the right way are kept.
pub fn belts(layout: &Layout, kind: PartKind, path: &[Cell], fallback: Dir) -> Vec<PartSpec> {
    let mut place = Vec::new();
    for (index, cell) in path.iter().enumerate() {
        let came = index.checked_sub(1).and_then(|before| path[before].dir_to(*cell));
        let goes = path.get(index + 1).and_then(|next| cell.dir_to(*next));
        let dir = goes.or(came).unwrap_or(fallback);
        let first = index == 0 && path.len() > 1;
        let last = index + 1 == path.len() && index > 0;
        let Some(part) = layout.part_at(*cell) else {
            place.push(PartSpec::new(kind, *cell, dir));
            continue;
        };
        let spec = &part.spec;
        if first {
            place.extend(start_on(layout, kind, spec, dir));
            continue;
        }
        if last && came.is_some_and(|came| takes_from(spec, *cell, came.back())) {
            continue;
        }
        let straight = came.is_none() || goes.is_none() || came == goes;
        if spec.kind.is_belt() {
            let crossing = came == goes && came.is_some_and(|came| can_cross(layout, spec, came));
            if crossing {
                let mirror = came == Some(spec.dir.left());
                place.push(PartSpec::new(PartKind::Crossing, *cell, spec.dir).mirrored(mirror));
            } else {
                place.push(PartSpec::new(kind, *cell, dir));
            }
            continue;
        }
        let kept =
            straight && (spec.dir == dir && spec.kind.size() == (1, 1) || carries(spec, dir));
        if !kept {
            // A machine is in the way. The belt stops in front of it.
            break;
        }
    }
    place
}

/// Whether a drag goes across a belt and leaves it as it is. The belt that is dragged on may have
/// ended here before.
fn can_cross(layout: &Layout, spec: &PartSpec, came: Dir) -> bool {
    let shape = belt_shape(layout, spec);
    let ends_here = [(spec.dir.right(), 0b011), (spec.dir.left(), 0b101)];
    let is_across = came != spec.dir && came != spec.dir.back();
    is_across
        && (shape == BeltShape::Straight
            || ends_here.iter().any(|(dir, fed)| *dir == came && shape == BeltShape::Merge(*fed)))
}

/// Whether `spec` takes bags that come over side `side` of `cell`.
fn takes_from(spec: &PartSpec, cell: Cell, side: Dir) -> bool {
    spec.entries().iter().any(|port| port.cell == cell && port.side == side)
}

/// Whether a crossing already has a lane in this direction.
fn carries(spec: &PartSpec, dir: Dir) -> bool {
    let second = if spec.mirror { spec.dir.left() } else { spec.dir.right() };
    spec.kind == PartKind::Crossing && (dir == spec.dir || dir == second)
}

fn start_on(layout: &Layout, kind: PartKind, spec: &PartSpec, dir: Dir) -> Option<PartSpec> {
    if !spec.kind.is_belt() || spec.dir == dir {
        return None;
    }
    let leads_on = layout.taker(spec.exits()[0]).is_some();
    let sideways = dir != spec.dir.back();
    if leads_on && sideways && belt_shape(layout, spec) == BeltShape::Straight {
        let mirror = dir == spec.dir.left();
        return Some(PartSpec::new(PartKind::Diverter, spec.cell, spec.dir).mirrored(mirror));
    }
    (!leads_on && sideways).then(|| PartSpec::new(kind, spec.cell, dir))
}

/// A loop that is drawn over an old one takes its place, or leads a stretch of it around.
#[derive(Clone, Debug, Default, PartialEq, Eq)]
pub struct RingPlan {
    /// What is left of the old loop.
    pub remove: Vec<Cell>,
    pub place: Vec<PartSpec>,
}

/// The loop of [`ring`]. Exits of an old loop that still lie on it stay, with their rules.
pub fn ring_over(layout: &Layout, a: Cell, b: Cell, clockwise: bool) -> RingPlan {
    let mut place = ring(a, b, clockwise);
    if let Some(bend) = bend(layout, a, b) {
        return bend;
    }
    let mut old: BTreeSet<Cell> = BTreeSet::new();
    for spec in &mut place {
        if track_at(layout, spec.cell).is_none() {
            continue;
        }
        old.extend(connected_track(layout, spec.cell));
        keep_exit(layout, spec);
    }
    let new: BTreeSet<Cell> = place.iter().map(|spec| spec.cell).collect();
    RingPlan { remove: old.difference(&new).copied().collect(), place }
}

/// A rectangle over a straight stretch of a loop leads the loop along its other three sides. That is
/// how one loop gets long: tooth by tooth.
fn bend(layout: &Layout, a: Cell, b: Cell) -> Option<RingPlan> {
    let sides = ring(a, b, true).into_iter().map(|spec| spec.cell);
    let shared: BTreeSet<Cell> = sides.filter(|cell| track_at(layout, *cell).is_some()).collect();
    let dir_of = |cell: Cell| track_at(layout, cell).map(|spec| spec.dir);
    let mut starts = shared.iter().filter(|cell| {
        let follows = |other: &Cell| dir_of(*other).is_some_and(|dir| other.step(dir) == **cell);
        !shared.iter().any(follows)
    });
    let (first, None) = (*starts.next()?, starts.next()) else { return None };
    let dir = dir_of(first)?;
    let last = first.offset(dir, shared.len() as i16 - 1);
    let is_straight = (0..shared.len() as i16 - 1)
        .map(|step| first.offset(dir, step))
        .all(|cell| shared.contains(&cell) && dir_of(cell) == Some(dir));
    if shared.len() < 2 || !is_straight || !shared.contains(&last) {
        return None;
    }
    // Of both ways round, the one that does not begin along the old track.
    let around = [true, false].into_iter().find_map(|clockwise| {
        let mut sides = ring(a, b, clockwise);
        let at = sides.iter().position(|spec| spec.cell == first)?;
        sides.rotate_left(at);
        (sides[0].dir != dir).then_some(sides)
    })?;
    let mut place: Vec<PartSpec> =
        around.into_iter().take_while(|spec| spec.cell != last).collect();
    keep_exit(layout, &mut place[0]);
    // The old track goes on here, but an exit back into the new bend would be none.
    let end = track_at(layout, last)?;
    let comes_from = place[place.len() - 1].dir.back();
    if end.kind == PartKind::SorterExit && end.exit_side().1 == comes_from {
        place.push(PartSpec::new(PartKind::SorterTrack, last, end.dir));
    }
    let remove = shared.into_iter().filter(|cell| *cell != first && *cell != last).collect();
    Some(RingPlan { remove, place })
}

fn track_at(layout: &Layout, cell: Cell) -> Option<&PartSpec> {
    layout.part_at(cell).map(|part| &part.spec).filter(|spec| spec.kind.is_track())
}

/// An exit that stands where new track comes stays on it, if the new track passes its side.
fn keep_exit(layout: &Layout, spec: &mut PartSpec) {
    let exit = track_at(layout, spec.cell).filter(|old| old.kind == PartKind::SorterExit);
    let Some(exit) = exit else { return };
    let side = exit.exit_side().1;
    if side != spec.dir && side != spec.dir.back() {
        let exit = PartSpec { dir: spec.dir, ..exit.clone() };
        *spec = exit.mirrored(side == spec.dir.left());
    }
}

/// All track that one can get to from `start`, forwards or backwards.
fn connected_track(layout: &Layout, start: Cell) -> BTreeSet<Cell> {
    let dir_of = |cell: Cell| {
        layout.part_at(cell).filter(|part| part.spec.kind.is_track()).map(|part| part.spec.dir)
    };
    let mut found = BTreeSet::from([start]);
    let mut open = vec![start];
    while let Some(cell) = open.pop() {
        for side in Dir::ALL {
            let next = cell.step(side);
            let leads_there = dir_of(cell) == Some(side) && dir_of(next).is_some();
            let comes_from = dir_of(next) == Some(side.back());
            if (leads_there || comes_from) && found.insert(next) {
                open.push(next);
            }
        }
    }
    found
}

/// A closed sorter loop along the edge of the rectangle between two corners. Empty when the
/// rectangle is thinner than two tiles.
pub fn ring(a: Cell, b: Cell, clockwise: bool) -> Vec<PartSpec> {
    let (left, right) = (a.x.min(b.x), a.x.max(b.x));
    let (top, bottom) = (a.y.min(b.y), a.y.max(b.y));
    if left == right || top == bottom {
        return Vec::new();
    }
    let mut specs = Vec::new();
    let mut track = |x: i16, y: i16, dir: Dir| {
        specs.push(PartSpec::new(PartKind::SorterTrack, Cell::new(x, y), dir));
    };
    if clockwise {
        (left..right).for_each(|x| track(x, top, Dir::East));
        (top..bottom).for_each(|y| track(right, y, Dir::South));
        (left + 1..=right).rev().for_each(|x| track(x, bottom, Dir::West));
        (top + 1..=bottom).rev().for_each(|y| track(left, y, Dir::North));
    } else {
        (left + 1..=right).rev().for_each(|x| track(x, top, Dir::West));
        (top..bottom).for_each(|y| track(left, y, Dir::South));
        (left..right).for_each(|x| track(x, bottom, Dir::East));
        (top + 1..=bottom).rev().for_each(|y| track(right, y, Dir::North));
    }
    specs
}

/// A machine at `cell`. On a belt it takes over the direction of the belt, and its side exit
/// points at whatever already waits for bags there. On a bend it takes the way the bags come: what
/// was the bend becomes its side. A lost and found turns to the exit that leads to it.
pub fn machine(layout: &Layout, kind: PartKind, cell: Cell, dir: Dir, mirror: bool) -> PartSpec {
    let under = layout.part_at(cell).map(|part| &part.spec);
    let inline = under.filter(|spec| {
        let one_tile = spec.kind.size() == (1, 1) && !spec.kind.is_fixed();
        let fits = if kind == PartKind::SorterExit {
            spec.kind.is_track()
        } else {
            !spec.kind.is_track() && spec.kind != PartKind::Crossing
        };
        one_tile && fits
    });
    let dir = inline.map_or(dir, |spec| arrival(layout, spec, kind).unwrap_or(spec.dir));
    let spec = on_its_floor(PartSpec::new(kind, cell, dir));
    if kind == PartKind::LostFound {
        return towards_its_feeder(layout, spec);
    }
    let has_side = matches!(
        kind,
        PartKind::Diverter | PartKind::Scanner | PartKind::BigScanner | PartKind::SorterExit
    );
    if !has_side {
        return spec.mirrored(mirror && kind == PartKind::Crossing);
    }
    let waits = |mirror: bool| {
        let (slot, _) = spec.clone().mirrored(mirror).exit_side();
        let ports = spec.clone().mirrored(mirror).exits();
        ports.into_iter().filter(|port| port.slot == slot).any(|port| layout.taker(port).is_some())
    };
    let other = !waits(mirror) && waits(!mirror);
    spec.mirrored(mirror != other)
}

/// The way bags come round a bend, for a machine that takes them from behind and has a side exit.
fn arrival(layout: &Layout, belt: &PartSpec, kind: PartKind) -> Option<Dir> {
    let turns = matches!(kind, PartKind::Diverter | PartKind::Splitter) && belt.kind.is_belt();
    match belt_shape(layout, belt) {
        BeltShape::CurveLeft if turns => Some(belt.dir.right()),
        BeltShape::CurveRight if turns => Some(belt.dir.left()),
        _ => None,
    }
}

fn towards_its_feeder(layout: &Layout, spec: PartSpec) -> PartSpec {
    let is_fed = |spec: &PartSpec| spec.entries().iter().any(|port| layout.feeder(*port).is_some());
    turned_until(spec, is_fed)
}

/// Turned to the right as often as it takes, or not at all when no way is right.
fn turned_until(spec: PartSpec, is_right: impl Fn(&PartSpec) -> bool) -> PartSpec {
    (0..4).map(|turns| turned(&spec, turns)).find(is_right).unwrap_or(spec)
}

fn turned(spec: &PartSpec, turns: usize) -> PartSpec {
    PartSpec { dir: Dir::from_index(spec.dir.index() + turns), ..spec.clone() }
}

/// A slide starts upstairs, whichever floor the player looks at.
fn on_its_floor(spec: PartSpec) -> PartSpec {
    if spec.is_on_its_floor() { spec } else { PartSpec { cell: spec.cell.other_floor(), ..spec } }
}

/// The two stations of a cart: bags get on at `from` and off at `to`. Both point along the longer
/// leg of the way; `turns` turns the second one to the right.
pub fn cart(from: Cell, to: Cell, turns: usize) -> Vec<PartSpec> {
    let (dx, dy) = (to.x - from.x, to.y - from.y);
    let dir = match (dx.abs() >= dy.abs(), dx >= 0, dy >= 0) {
        (true, true, _) => Dir::East,
        (true, false, _) => Dir::West,
        (false, _, true) => Dir::South,
        (false, _, false) => Dir::North,
    };
    let turned = Dir::from_index(dir.index() + turns);
    let station = |kind, cell, dir, other| PartSpec {
        config: Config::Partner(other),
        ..PartSpec::new(kind, cell, dir)
    };
    vec![station(PartKind::CartStart, from, dir, to), station(PartKind::CartEnd, to, turned, from)]
}

/// The stations of [`cart`] for belts that are there already: the first one takes bags from the belt
/// that leads to it, the second one hands them to a belt or gate beside it. `turns` turns that one.
pub fn cart_between(layout: &Layout, from: Cell, to: Cell, turns: usize) -> Vec<PartSpec> {
    let mut stations = cart(from, to, 0).into_iter();
    let (Some(start), Some(end)) = (stations.next(), stations.next()) else { return Vec::new() };
    let is_awaited =
        |spec: &PartSpec| spec.exits().iter().any(|port| layout.taker(*port).is_some());
    let end = turned(&turned_until(end, is_awaited), turns);
    vec![towards_its_feeder(layout, start), end]
}

/// Copies parts so that `anchor` lands on `target`, turned right `turns` times around it. A part
/// that lies on the other floor than `anchor` lies on the other floor than `target` too. A station
/// without its other half is left out.
pub fn moved(specs: &[PartSpec], anchor: Cell, target: Cell, turns: usize) -> Vec<PartSpec> {
    let (from, to) = (anchor.downstairs(), target.downstairs());
    let place = |cell: Cell| {
        let at = cell.downstairs();
        let (mut x, mut y) = (at.x - from.x, at.y - from.y);
        for _ in 0..turns % 4 {
            (x, y) = (-y, x);
        }
        let changes = cell.is_upstairs() != anchor.is_upstairs();
        let below = Cell::new(to.x + x, to.y + y);
        if changes != target.is_upstairs() { below.other_floor() } else { below }
    };
    let is_whole = |spec: &&PartSpec| {
        spec.partner().is_none_or(|cell| specs.iter().any(|other| other.cell == cell))
    };
    specs
        .iter()
        .filter(is_whole)
        .map(|spec| {
            let dir = Dir::from_index(spec.dir.index() + turns);
            let config = match spec.config {
                Config::Partner(cell) => Config::Partner(place(cell)),
                ref other => other.clone(),
            };
            on_its_floor(PartSpec { cell: place(spec.cell), dir, config, ..spec.clone() })
        })
        .collect()
}
