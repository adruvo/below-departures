//! A transport line: belts that follow each other, stored as the gaps between the bags.
//!
//! A line that moves changes one number, however many bags it carries. Positions are measured
//! from the start of the line; a bag covers `front - length .. front`. The front bag stores its
//! distance to the end of the line, every other bag its distance to the bag before it.
//!
//! A bag changes lines when its front reaches the end. Its rear then still lies on the old line:
//! the tail of the new line is negative until it is through, and that overhang keeps the next
//! bag back.

use std::collections::VecDeque;

use crate::bag::{BagId, Nature};
use crate::geometry::{Piece, Point, Window};
use crate::grid::Cell;
use crate::part::{PartId, Slot};
use crate::units::SPEED_BELT;

pub type LineId = u32;
pub const NO_LINE: LineId = u32::MAX;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Item {
    pub bag: BagId,
    pub gap: i32,
    pub length: i32,
    pub nature: Nature,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum LineEnd {
    /// Nothing takes the bags. They wait.
    Dead,
    /// Straight on to another line: a change of speed, or a ring of belts closing.
    Line(LineId),
    /// The middle of a part that decides what happens.
    Node(PartId),
}

/// A lane of a part that is part of a line.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct LaneRef {
    pub part: PartId,
    pub cell: Cell,
    pub slot: Slot,
    pub start: i32,
    pub length: i32,
    /// Has an entry side / an exit side (see [`crate::shape::Lane`]).
    pub enters: bool,
    pub leaves: bool,
}

#[derive(Clone, Debug)]
pub struct Line {
    pub lanes: Vec<LaneRef>,
    /// Start along the line and form, for drawing.
    pub pieces: Vec<(i32, Piece)>,
    /// Ground it covers, for drawing.
    pub bounds: Window,
    pub length: i32,
    pub speed: i32,
    pub curved: bool,
    pub end: LineEnd,
    items: VecDeque<Item>,
    /// Index of the first item after the front one that has a gap before it.
    first_gap: usize,
    /// Rear end of the last bag. The whole length when the line is empty.
    tail: i32,
    /// Bags too long to take curves at top speed.
    pub long_bags: u32,
    pub animals: u32,
    /// Bags too wide for an early store.
    pub wide_bags: u32,
    /// Where the first early store of this line begins.
    pub rack: Option<i32>,
    /// The last bag moved its full step in the latest tick.
    pub moving: bool,
    /// Bags at the front that did not move in the latest tick.
    pub standing: usize,
    /// Energy per second while it carries bags.
    pub power: u32,
    /// The part of it that heats racks in a cold hall, also while the bags in them stand.
    pub warmth: u32,
    /// How far the belt ran in total, for drawing.
    pub travel: i64,
    /// Line the last bag came from, for drawing its overhanging rear.
    pub from: LineId,
    /// Tick in which this line was moved last.
    pub stepped: u32,
    /// Ticks it has been full without moving on, see [`crate::jam`].
    pub(crate) stuck: u32,
}

impl Line {
    pub fn new(
        lanes: Vec<LaneRef>,
        pieces: Vec<(i32, Piece)>,
        length: i32,
        speed: i32,
        curved: bool,
    ) -> Self {
        Self {
            lanes,
            bounds: Window::around(pieces.iter().map(|(_, piece)| piece)),
            pieces,
            length,
            speed,
            curved,
            end: LineEnd::Dead,
            items: VecDeque::new(),
            first_gap: 1,
            tail: length,
            long_bags: 0,
            animals: 0,
            wide_bags: 0,
            rack: None,
            moving: true,
            standing: 0,
            power: 0,
            warmth: 0,
            travel: 0,
            from: NO_LINE,
            stepped: u32::MAX,
            stuck: 0,
        }
    }

    /// Identity of the line: where it starts. The same in every build of the same plan.
    pub fn key(&self) -> (Cell, Slot) {
        (self.lanes[0].cell, self.lanes[0].slot)
    }

    /// What it draws right now.
    pub fn draw(&self) -> u32 {
        match (self.items.is_empty(), self.moving) {
            (true, _) => 0,
            (false, true) => self.power,
            (false, false) => self.warmth,
        }
    }

    pub fn items(&self) -> &VecDeque<Item> {
        &self.items
    }

    pub fn head(&self) -> Option<&Item> {
        self.items.front()
    }

    pub fn tail(&self) -> i32 {
        self.tail
    }

    /// Speed this tick: a long bag slows down a top speed line that has curves.
    pub fn pace(&self) -> i32 {
        if self.long_bags > 0 && self.curved && self.speed > crate::units::SPEED_FAST {
            SPEED_BELT
        } else {
            self.speed
        }
    }

    /// Moves everything by up to `step`. The front bag keeps `limit` distance to the end.
    pub fn advance(&mut self, step: i32, limit: i32) {
        let count = self.items.len();
        let mut rest = step;
        let mut head_step = 0;
        if let Some(head) = self.items.front_mut() {
            head_step = (head.gap - limit).clamp(0, rest);
            head.gap -= head_step;
            rest -= head_step;
        }
        let mut index = self.first_gap.max(1);
        while rest > 0 && index < count {
            let item = &mut self.items[index];
            let taken = item.gap.min(rest);
            item.gap -= taken;
            rest -= taken;
            if item.gap == 0 {
                index += 1;
            }
        }
        self.first_gap = index;
        self.standing = if head_step > 0 { 0 } else { index.min(count) };
        let moved = step - rest;
        self.moving = count == 0 || moved == step;
        if count > 0 {
            self.tail += moved;
        }
        self.travel += i64::from(if count == 0 { step } else { moved });
    }

    /// The motor is broken: nothing moves.
    pub fn halt(&mut self) {
        self.moving = false;
        self.standing = self.items.len();
    }

    /// Adds a bag behind the last one. Its front is put at `front`, or further back if the
    /// bag before it is in the way.
    pub fn push(&mut self, bag: BagId, length: i32, front: i32, nature: Nature) {
        let front = front.min(self.tail);
        let gap = self.tail - front;
        self.items.push_back(Item { bag, gap, length, nature });
        self.tail = front - length;
        if let Some(count) = self.count_of(nature) {
            *count += 1;
        }
    }

    pub fn pop(&mut self) -> Option<Item> {
        let head = self.items.pop_front()?;
        if let Some(next) = self.items.front_mut() {
            next.gap += head.length + head.gap;
        } else {
            self.tail = self.length;
        }
        self.first_gap = self.first_gap.saturating_sub(1).max(1);
        if let Some(count) = self.count_of(head.nature) {
            *count -= 1;
        }
        Some(head)
    }

    /// Takes a bag out of the queue. Those behind it get its place as a gap.
    pub fn remove(&mut self, index: usize) -> Option<Item> {
        if index == 0 {
            return self.pop();
        }
        let item = self.items.remove(index)?;
        if let Some(next) = self.items.get_mut(index) {
            next.gap += item.length + item.gap;
        } else {
            self.tail += item.length + item.gap;
        }
        self.first_gap = self.first_gap.min(index);
        if let Some(count) = self.count_of(item.nature) {
            *count -= 1;
        }
        Some(item)
    }

    /// The counter of the kinds of bags a line has to know about.
    fn count_of(&mut self, nature: Nature) -> Option<&mut u32> {
        match nature {
            Nature::Long => Some(&mut self.long_bags),
            Nature::Alive => Some(&mut self.animals),
            Nature::Wide => Some(&mut self.wide_bags),
            Nature::Plain | Nature::Fragile | Nature::Sealed | Nature::Soft => None,
        }
    }

    /// Bags with the position of their front, first bag first.
    pub fn fronts(&self) -> impl Iterator<Item = (Item, i32)> + '_ {
        let mut end = self.length;
        self.items.iter().map(move |item| {
            let front = end - item.gap;
            end = front - item.length;
            (*item, front)
        })
    }

    /// Lane that contains position `at`.
    pub fn lane_at(&self, at: i32) -> &LaneRef {
        let index = self.lanes.partition_point(|lane| lane.start <= at.max(0));
        &self.lanes[index.max(1) - 1]
    }

    /// Point at `at`, running on in a straight line before the start.
    pub fn point(&self, at: i32) -> Point {
        let index = self.pieces.partition_point(|(start, _)| *start <= at).max(1) - 1;
        let (start, piece) = &self.pieces[index];
        piece.point(at - start)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::units::TILE;

    fn line(length: i32) -> Line {
        let lane = LaneRef {
            part: 0,
            cell: Cell::new(0, 0),
            slot: 0,
            start: 0,
            length,
            enters: true,
            leaves: true,
        };
        Line::new(vec![lane], Vec::new(), length, 120, false)
    }

    fn fronts(line: &Line) -> Vec<i32> {
        line.fronts().map(|(_, front)| front).collect()
    }

    #[test]
    fn bags_keep_their_gaps_while_moving() {
        let mut belt = line(5 * TILE);
        belt.push(0, 800, 3000, Nature::Plain);
        belt.push(1, 800, 1000, Nature::Plain);
        belt.advance(120, 0);
        assert_eq!(fronts(&belt), [3120, 1120]);
        assert_eq!(belt.tail(), 320);
    }

    #[test]
    fn bags_close_up_behind_a_stop() {
        let mut belt = line(3000);
        belt.push(0, 800, 2950, Nature::Plain);
        belt.push(1, 800, 2050, Nature::Plain);
        belt.push(2, 800, 500, Nature::Plain);
        belt.advance(120, 0);
        assert_eq!(fronts(&belt), [3000, 2170, 620]);
        belt.advance(120, 0);
        assert_eq!(fronts(&belt), [3000, 2200, 740]);
        for _ in 0..10 {
            belt.advance(120, 0);
        }
        assert_eq!(fronts(&belt), [3000, 2200, 1400]);
        assert!(!belt.moving);
    }

    #[test]
    fn taking_the_front_bag_keeps_the_others_in_place() {
        let mut belt = line(3000);
        belt.push(0, 800, 3000, Nature::Plain);
        belt.push(1, 800, 2200, Nature::Plain);
        belt.push(2, 800, 900, Nature::Plain);
        assert_eq!(belt.pop().unwrap().bag, 0);
        assert_eq!(fronts(&belt), [2200, 900]);
        belt.advance(100, 0);
        assert_eq!(fronts(&belt), [2300, 1000]);
        belt.pop();
        belt.pop();
        assert_eq!(belt.tail(), 3000);
        assert!(belt.pop().is_none());
    }

    #[test]
    fn a_limit_holds_the_front_bag_back() {
        let mut belt = line(2000);
        belt.push(0, 500, 1500, Nature::Plain);
        belt.advance(400, 300);
        assert_eq!(fronts(&belt), [1700]);
        belt.advance(400, 300);
        assert_eq!(fronts(&belt), [1700]);
    }

    #[test]
    fn a_bag_taken_out_leaves_its_place_empty() {
        let mut belt = line(6 * TILE);
        belt.push(1, 800, 3000, Nature::Plain);
        belt.push(2, 1000, 2000, Nature::Wide);
        belt.push(3, 800, 900, Nature::Plain);
        assert_eq!(belt.remove(1).map(|item| item.bag), Some(2));
        let fronts: Vec<(BagId, i32)> = belt.fronts().map(|(item, at)| (item.bag, at)).collect();
        assert_eq!(fronts, [(1, 3000), (3, 900)]);
        assert_eq!((belt.tail(), belt.wide_bags), (100, 0));
        belt.remove(1);
        assert_eq!(belt.tail(), 2200, "behind the first bag");
    }
}
