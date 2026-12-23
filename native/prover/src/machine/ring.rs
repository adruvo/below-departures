//! One loop below all gates.

use sim::grid::{Cell, Dir};
use sim::part::{PartKind, PartSpec};
use sim::planner;
use sim::rule::{Rule, Status};
use sim::world::World;

use super::{End, Hatch, Pier, Plan, TRUNK_ROW};

/// Rows of the loop, and how far down it bends.
pub(super) const LOOP_TOP: i16 = 3;
pub(super) const LOOP_BOTTOM: i16 = 5;
const DEEPEST: i16 = 12;
const DEEPEST_FROM_SOUTH: i16 = 22;
/// Columns for the lost and found of a loop that bends.
const ROOM_FOR_LOST: i16 = 2;
/// Trays for ten bags that wait, and those of a loop without bends that are free for them.
const RIDERS_IN_TEN: usize = 13;
const PLAIN: usize = 40;

impl Plan<'_> {
    /// One loop below all gates. It carries two halls; the first of three has a belt of its own
    /// between the loop and the gates.
    pub(super) fn circle(&mut self, pier: &Pier, ends: &[End], teeth: i16) {
        let belt = self.belt;
        let (first, last) = (pier.gates[0].1, pier.gates[pier.gates.len() - 1].1);
        let west = ends.iter().filter(|end| end.dir == Dir::East).map(|end| end.cell.x).max();
        let east = ends.iter().filter(|end| end.dir == Dir::West).map(|end| end.cell.x).min();
        let (alone, ends) =
            if ends.len() > 2 && teeth == 0 { ends.split_at(1) } else { ends.split_at(0) };
        let count = ends.len() as i16;
        // Belts from halls in the south come up right below it.
        let risers = || ends.iter().filter(|end| end.dir == Dir::North).map(|end| end.cell.x);
        let left = west.map_or(first - 2, |x| (x + 2).min(first - 2));
        let left = risers().fold(left, |left, x| left.min(x - 1));
        // Where the belts of the halls come up, east of their yards.
        let up = west.map_or(left, |x| (x + 1).max(left + 3));
        let right = east.map_or(last + 2, |x| (x - 1).max(last + 2));
        let right = risers().fold(right, |right, x| right.max(x + 1));
        let corners = (Cell::new(left, LOOP_TOP), Cell::new(right, LOOP_BOTTOM));
        if teeth == 0 {
            self.canvas.extend(planner::ring(corners.0, corners.1, true));
        } else {
            let from =
                if west.is_some() { up + count + ROOM_FOR_LOST } else { left + ROOM_FOR_LOST };
            let risers: Vec<i16> = risers().collect();
            let bottom = deepest(ends);
            self.canvas.extend(track(&self.with_teeth(corners, from, teeth, bottom, &risers)));
        }
        for (index, End { cell: end, dir, .. }) in ends.iter().enumerate() {
            let column = match dir {
                Dir::East => up + index as i16,
                Dir::West => right - 1 - index as i16,
                _ => end.x,
            };
            let way = [(end.x, end.y), (column, end.y), (column, LOOP_BOTTOM)];
            self.canvas.lay(belt, if end.x == column { &way[1..] } else { &way });
        }
        for (stand, x) in &pier.gates {
            // One exit takes every other tray. Two keep a big flight from going round and round.
            for column in [*x - 1, *x + 1] {
                let exit = Cell::new(column, LOOP_TOP);
                let exit = PartSpec::new(PartKind::SorterExit, exit, Dir::East).mirrored(true);
                self.canvas.put(exit.with_rule(self.rule(*stand)));
                self.canvas.lay(belt, &[(column, LOOP_TOP - 1), (column, 1), (*x, 1)]);
            }
            self.canvas.lay(belt, &[(*x, 1), (*x, 0)]);
        }
        if let Some(end) = alone.first() {
            self.over_the_loop(pier, end.cell, left - 1, right + 1);
        }
        for (index, hatch) in pier.hatches.iter().enumerate() {
            self.canvas.put(PartSpec::new(PartKind::Reader, Cell::new(hatch.x, 1), Dir::South));
            if hatch.is_here {
                self.canvas.lay(belt, &[(hatch.x, 2), (hatch.x, LOOP_TOP)]);
            } else {
                let goal = left + 4 + count + index as i16;
                self.change_pier(hatch, Cell::new(goal, LOOP_BOTTOM + 2));
            }
        }
        let lost =
            |x: i16| PartSpec::new(PartKind::LostFound, Cell::new(x, LOOP_BOTTOM + 1), Dir::South);
        let is_free = |x: &i16| lost(*x).cells().all(|cell| self.canvas.at(cell).is_none());
        if let Some(x) = (left + 1..right).rev().find(is_free) {
            let late = PartSpec::new(PartKind::SorterExit, Cell::new(x, LOOP_BOTTOM), Dir::West);
            self.canvas.put(late.mirrored(true).with_rule(Rule::status(Status::Late)));
            self.canvas.put(lost(x));
        }
    }

    /// The belt of the first hall: up in column `west`, past all gates, down in column `east`.
    fn over_the_loop(&mut self, pier: &Pier, end: Cell, west: i16, east: i16) {
        let (belt, row, below) = (self.belt, TRUNK_ROW, LOOP_BOTTOM + 1);
        if end.x > west {
            let around = below + 3;
            self.canvas.lay(belt, &[(end.x, end.y), (end.x, around), (west, around), (west, row)]);
        } else {
            self.canvas.lay(belt, &[(end.x, end.y), (west, end.y), (west, row)]);
        }
        self.canvas.lay(belt, &[(west, row), (east, row), (east, below)]);
        self.canvas.put(PartSpec::new(PartKind::LostFound, Cell::new(east, below), Dir::South));
        for (stand, x) in &pier.gates {
            let door = PartSpec::new(PartKind::Diverter, Cell::new(*x, row), Dir::East);
            self.canvas.put(door.mirrored(true).with_rule(self.rule(*stand)));
        }
    }

    /// Bags that change the pier turn off next to their hatch and take a cart.
    fn change_pier(&mut self, hatch: &Hatch, to: Cell) {
        let door = Cell::new(hatch.x, 2);
        let turn_off = PartSpec::new(PartKind::Diverter, door, Dir::South).mirrored(true);
        self.canvas.put(turn_off.with_rule(Rule::flights(hatch.flights.clone())));
        let pair = planner::cart(door.step(Dir::East), to, 0).into_iter().map(|station| {
            let dir = if station.kind == PartKind::CartStart { Dir::East } else { Dir::North };
            PartSpec { dir, ..station }
        });
        self.canvas.extend(pair);
    }

    /// The rectangle between two corners, clockwise, its lower side bent down again and again from
    /// the east until column `from`.
    fn with_teeth(
        &self,
        (a, b): (Cell, Cell),
        from: i16,
        teeth: i16,
        bottom: i16,
        risers: &[i16],
    ) -> Vec<Cell> {
        let layout = &self.world.layout;
        let mut path: Vec<Cell> = (a.x..=b.x).map(|x| Cell::new(x, a.y)).collect();
        path.extend((a.y + 1..b.y).map(|y| Cell::new(b.x, y)));
        let (mut x, mut left) = (b.x, teeth);
        while x > a.x {
            let is_free = |x: i16| {
                !risers.contains(&x)
                    && (b.y + 1..=bottom).all(|y| layout.is_usable(Cell::new(x, y)))
            };
            if left > 0 && x > from && is_free(x) && is_free(x - 1) {
                path.extend((b.y..=bottom).map(|y| Cell::new(x, y)));
                path.extend((b.y..=bottom).rev().map(|y| Cell::new(x - 1, y)));
                left -= 1;
                x -= 2;
            } else {
                path.push(Cell::new(x, b.y));
                x -= 1;
            }
        }
        path.extend((a.y + 1..=b.y).rev().map(|y| Cell::new(a.x, y)));
        path
    }
}

/// How often the loop has to bend so that so many bags can ride on it while they wait.
pub(super) fn teeth(waiting: usize, bottom: i16) -> i16 {
    let more = (waiting * RIDERS_IN_TEN / 10).saturating_sub(PLAIN);
    more.div_ceil(2 * (bottom - LOOP_BOTTOM) as usize) as i16
}

/// The last row for bends: halls in the south leave more room than those at the side.
fn deepest(ends: &[End]) -> i16 {
    let south = ends.iter().filter(|end| end.dir == Dir::North).map(|end| end.cell.y - 2);
    south.min().map_or(DEEPEST, |row| row.min(DEEPEST_FROM_SOUTH))
}

/// The same before anything is drawn.
pub(super) fn room_below(world: &World, halls: &[usize]) -> i16 {
    let is_south = |hall: &usize| world.content.airport.sources[*hall].dir == Dir::North;
    if halls.iter().all(is_south) { DEEPEST_FROM_SOUTH } else { DEEPEST }
}

/// A closed loop of track over these cells.
pub(crate) fn track(path: &[Cell]) -> Vec<PartSpec> {
    let next = path.iter().skip(1).chain(path.first());
    let pairs = path.iter().zip(next);
    pairs
        .filter_map(|(cell, next)| {
            Some(PartSpec::new(PartKind::SorterTrack, *cell, cell.dir_to(*next)?))
        })
        .collect()
}
