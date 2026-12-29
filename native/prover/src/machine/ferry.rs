//! An airport in parts that no belt joins. Bags are sorted by the part they fly from behind their
//! hall and take a cart there. On the other side a short belt or a small loop finds the gate.
//!
//! ```text
//!   hall - yard - D -- D -- cart       gate   gate   gate
//!                 |    |                 |      |      |
//!                cart cart             +-D------D------D--- lost and found
//!                                      +-<--<--<--<--<--+
//!                                          |  |  |
//!                                         carts come in
//! ```

use sim::grid::{Cell, Dir};
use sim::part::{PartKind, PartSpec};
use sim::planner;
use sim::rule::{Rule, Status};

use super::ring::{LOOP_BOTTOM, LOOP_TOP};
use super::{End, Hatch, Pier, Plan};

/// Carts arrive here, two fields long, and leave to the north.
const DOCK: i16 = LOOP_BOTTOM + 2;

/// Fields between a loop and a cart.
const QUEUE: i16 = 2;

impl Plan<'_> {
    pub(super) fn ferry(&mut self, parts: &[Pier], ends: &[End], rings: bool) {
        for pier in parts {
            if rings {
                self.small_loop(pier);
            } else {
                self.short_belt(pier);
            }
        }
        for end in ends {
            let goals: Vec<&Pier> =
                parts.iter().filter(|pier| pier.halls.contains(&end.hall)).collect();
            self.share_out(*end, &goals);
        }
        let mut known: Vec<i16> = Vec::new();
        for hatch in parts.iter().flat_map(|pier| &pier.hatches) {
            if known.contains(&hatch.x) {
                continue;
            }
            known.push(hatch.x);
            let goes = |pier: &&Pier| {
                pier.hatches.iter().any(|other| other.x == hatch.x && !other.is_here)
            };
            let goals: Vec<&Pier> = parts.iter().filter(goes).collect();
            let home = parts.iter().find(|pier| (pier.reach.0..=pier.reach.1).contains(&hatch.x));
            match home {
                Some(home) => self.change_over(hatch, home, &goals, rings),
                None => self.leave_empty_part(hatch, &goals),
            }
        }
    }

    fn rule_for(&self, pier: &Pier) -> Rule {
        let stands: Vec<u8> = pier.gates.iter().map(|(stand, _)| *stand).collect();
        let flights = self.world.flights.active();
        Rule::flights(
            flights.filter(|(_, f)| stands.contains(&f.stand)).map(|(id, _)| id).collect(),
        )
    }

    /// Past all gates of a part and out into lost and found; bags get on along the row below.
    fn short_belt(&mut self, pier: &Pier) {
        let (belt, west, east) = (self.belt, pier.reach.0, pier.reach.1);
        let way =
            [(east - 1, LOOP_BOTTOM), (west, LOOP_BOTTOM), (west, LOOP_TOP), (east - 1, LOOP_TOP)];
        self.canvas.lay(belt, &way);
        let end = Cell::new(east - 1, LOOP_TOP);
        self.canvas.put(PartSpec::new(PartKind::LostFound, end, Dir::East));
        for (stand, x) in &pier.gates {
            let door = PartSpec::new(PartKind::Diverter, Cell::new(*x, LOOP_TOP), Dir::East);
            self.canvas.put(door.mirrored(true).with_rule(self.rule(*stand)));
            self.canvas.lay(belt, &[(*x, LOOP_TOP - 1), (*x, 0)]);
        }
    }

    fn small_loop(&mut self, pier: &Pier) {
        let belt = self.belt;
        let corners = (Cell::new(pier.reach.0, LOOP_TOP), Cell::new(pier.reach.1, LOOP_BOTTOM));
        self.canvas.extend(planner::ring(corners.0, corners.1, true));
        for (stand, x) in &pier.gates {
            // The other side of the gate belongs to the hatch.
            let exit = PartSpec::new(PartKind::SorterExit, Cell::new(x + 1, LOOP_TOP), Dir::East);
            self.canvas.put(exit.mirrored(true).with_rule(self.rule(*stand)));
            self.canvas.lay(belt, &[(x + 1, LOOP_TOP - 1), (x + 1, 1), (*x, 1), (*x, 0)]);
        }
        let x = pier.reach.1 - 1;
        let late = PartSpec::new(PartKind::SorterExit, Cell::new(x, LOOP_BOTTOM), Dir::West);
        self.canvas.put(late.mirrored(true).with_rule(Rule::status(Status::Late)));
        let lost = Cell::new(x, LOOP_BOTTOM + 1);
        self.canvas.put(PartSpec::new(PartKind::LostFound, lost, Dir::South));
    }

    /// Behind a hall: a diverter and a cart for every part, the last one takes what is left.
    fn share_out(&mut self, end: End, goals: &[&Pier]) {
        let mut at = end.cell;
        let (left, right) = (end.dir.left(), end.dir.left().back());
        for (index, pier) in goals.iter().enumerate() {
            let Some(to) = self.dock(pier) else { return };
            let is_last = index + 1 == goals.len();
            if is_last && [at, at.step(end.dir)].into_iter().all(|cell| self.is_free(cell)) {
                self.fly(at, end.dir, to);
                return;
            }
            let mut side = None;
            while side.is_none() && self.is_free(at) {
                let has_room = |side: &Dir| {
                    let first = at.step(*side);
                    [first, first.step(*side)].into_iter().all(|cell| self.is_free(cell))
                };
                side = [left, right].into_iter().find(has_room);
                if side.is_none() {
                    self.canvas.put(PartSpec::new(self.belt, at, end.dir));
                    at = at.step(end.dir);
                }
            }
            let Some(side) = side else { return };
            self.canvas.put(if is_last {
                PartSpec::new(self.belt, at, side)
            } else {
                let door = PartSpec::new(PartKind::Diverter, at, end.dir);
                door.mirrored(side == left).with_rule(self.rule_for(pier))
            });
            self.fly(at.step(side), side, to);
            at = at.step(end.dir);
        }
    }

    pub(super) fn is_free(&self, cell: Cell) -> bool {
        self.world.layout.is_usable(cell) && self.canvas.at(cell).is_none()
    }

    pub(super) fn fly(&mut self, from: Cell, dir: Dir, to: Cell) {
        let pair = planner::cart(from, to, 0).into_iter().map(|station| {
            let dir = if station.kind == PartKind::CartStart { dir } else { Dir::North };
            PartSpec { dir, ..station }
        });
        self.canvas.extend(pair);
    }

    /// Room for a cart that arrives.
    fn dock(&self, pier: &Pier) -> Option<Cell> {
        let mut columns = (pier.reach.0 + 1..pier.reach.1).rev();
        let x = columns.find(|x| (DOCK - 1..=DOCK).all(|y| self.is_free(Cell::new(*x, y))))?;
        Some(Cell::new(x, DOCK))
    }

    /// Connecting bags get on the belt or loop of their part. Those for another one leave it again
    /// at a cart.
    fn change_over(&mut self, hatch: &Hatch, home: &Pier, goals: &[&Pier], rings: bool) {
        let reader = PartSpec::new(PartKind::Reader, Cell::new(hatch.x, 1), Dir::South);
        self.canvas.put(reader);
        let goal = if rings { LOOP_TOP } else { LOOP_BOTTOM };
        self.canvas.lay(self.belt, &[(hatch.x, 2), (hatch.x, goal)]);
        for pier in goals {
            let is_free = |x: &i16| {
                let on_belt = self.canvas.at(Cell::new(*x, LOOP_BOTTOM));
                on_belt.is_some_and(|spec| !spec.kind.has_rule())
                    && (DOCK - 1..=DOCK).all(|y| self.is_free(Cell::new(*x, y)))
            };
            let Some(x) = (home.reach.0 + 1..hatch.x).rev().find(is_free) else { return };
            let Some(to) = self.dock(pier) else { return };
            let kind = if rings { PartKind::SorterExit } else { PartKind::Diverter };
            let door = PartSpec::new(kind, Cell::new(x, LOOP_BOTTOM), Dir::West);
            self.canvas.put(door.mirrored(true).with_rule(self.rule_for(pier)));
            // A loop does not wait for a cart: what finds no room at the exit goes round once more.
            let queue = Cell::new(x, LOOP_BOTTOM + 1);
            let start = queue.offset(Dir::South, QUEUE);
            let has_room = |cell: &Cell| self.is_free(*cell);
            let has_queue = rings && [start, start.step(Dir::South)].iter().all(has_room);
            if has_queue {
                self.canvas.lay(self.belt, &[(x, queue.y), (x, start.y)]);
            }
            self.fly(if has_queue { start } else { queue }, Dir::South, to);
        }
    }

    /// From a part without a flight of its own today.
    fn leave_empty_part(&mut self, hatch: &Hatch, goals: &[&Pier]) {
        let reader = PartSpec::new(PartKind::Reader, Cell::new(hatch.x, 1), Dir::South);
        self.canvas.put(reader);
        // A cart does not fit below a low ceiling.
        let is_high = |y: &i16| !self.world.layout.is_low(Cell::new(hatch.x, *y));
        let row = (LOOP_TOP..DOCK).find(is_high).unwrap_or(LOOP_TOP);
        self.canvas.lay(self.belt, &[(hatch.x, 2), (hatch.x, row)]);
        let cell = Cell::new(hatch.x, row);
        self.share_out(End { hall: usize::MAX, cell, dir: Dir::South }, goals);
    }
}
