//! Sorter loops out of rectangles, also over loops that are there already.

use std::collections::BTreeSet;

use crate::command::CommandError;
use crate::grid::{Cell, Dir};
use crate::layout::Layout;
use crate::part::{PartKind, PartSpec};
use crate::rule::Condition;

/// A loop that is drawn over an old one takes its place, or leads a stretch of it around.
#[derive(Clone, Debug, Default, PartialEq, Eq)]
pub struct RingPlan {
    /// What is left of the old loop.
    pub remove: Vec<Cell>,
    pub place: Vec<PartSpec>,
    /// Why nothing can be built like this.
    pub problem: Option<CommandError>,
}

/// The loop of [`ring`]. Exits of an old loop that still lie on it stay, with their rules. One that
/// would tear off an exit with a rule is a problem.
pub fn ring_over(layout: &Layout, a: Cell, b: Cell, clockwise: bool) -> RingPlan {
    let mut plan = plan(layout, a, b, clockwise);
    let cells: BTreeSet<Cell> =
        plan.remove.iter().copied().chain(plan.place.iter().map(|spec| spec.cell)).collect();
    let has_rule = |cell: &Cell| {
        let rule = track_at(layout, *cell).and_then(PartSpec::rule);
        rule.is_some_and(|rule| rule.condition != Condition::None)
    };
    let is_exit = |spec: &PartSpec| spec.kind == PartKind::SorterExit;
    let stays = |cell: &Cell| plan.place.iter().any(|spec| spec.cell == *cell && is_exit(spec));
    if plan.place.is_empty() {
        plan.problem = Some(CommandError::TooSmall);
    } else if cells.iter().any(|cell| has_rule(cell) && !stays(cell)) {
        plan.problem = Some(CommandError::CutsExit);
    }
    plan
}

fn plan(layout: &Layout, a: Cell, b: Cell, clockwise: bool) -> RingPlan {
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
    RingPlan { remove: old.difference(&new).copied().collect(), place, problem: None }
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
    Some(RingPlan { remove, place, problem: None })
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
