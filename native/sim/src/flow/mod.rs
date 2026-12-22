//! One tick of moving bags. Lines move in network order, so whoever takes a bag has already
//! made room. At the end of its line a bag meets a [`LineEnd`]: another line, or a part that
//! decides (merge, diverter, scanner, chute...).

use crate::bag::{BagId, Bags};
use crate::content::Content;
use crate::event::{Event, Loss, Motion, MotionKind};
use crate::flight::Flights;
use crate::grid::Cell;
use crate::layout::Layout;
use crate::line::{LineEnd, LineId};
use crate::network::{Network, targets};
use crate::part::{IN_BACK, IN_LEFT, IN_RIGHT, Slot};
use crate::ring::TRAY_TICKS;
use crate::units::{HALF, LONGEST_BAG};

mod judge;
mod ring;

const WAYS_IN: [Slot; 3] = [IN_BACK, IN_LEFT, IN_RIGHT];

pub struct Flow<'a> {
    pub network: &'a mut Network,
    pub layout: &'a mut Layout,
    pub bags: &'a mut Bags,
    pub flights: &'a mut Flights,
    pub content: &'a Content,
    pub events: &'a mut Vec<Event>,
    pub motions: &'a mut Vec<Motion>,
    /// Ticks since the run started, never reset.
    pub clock: u32,
    /// Energy used, in units of one tick.
    pub energy: &'a mut u64,
}

/// What a part does with the bag in front of it.
enum Verdict {
    Wait,
    /// Through to this lane.
    Pass(Slot),
    /// Out of the airport below: loaded, lost or given up.
    Leave(Result<(), Loss>),
}

impl Flow<'_> {
    pub fn step(&mut self) {
        for index in 0..self.network.order.len() {
            let id = self.network.order[index];
            self.step_line(id);
        }
        if self.clock.is_multiple_of(TRAY_TICKS) {
            for index in 0..self.network.rings.len() {
                self.step_ring(index);
            }
        }
    }

    fn step_line(&mut self, id: LineId) {
        let line = self.network.line_mut(id);
        line.stepped = self.clock;
        let pace = line.pace();
        let Some(head) = line.head() else {
            line.advance(pace, 0);
            return;
        };
        let (end, near) = (line.end, head.gap < pace);
        if near && self.hand_over(id, pace) {
            // Two short bags can reach the end of a fast line in one tick, three cannot.
            if self.network.line(id).head().is_some_and(|head| head.gap < pace) {
                self.hand_over(id, pace);
            }
        }
        let line = self.network.line(id);
        let limit = match line.head() {
            Some(head) if head.gap < LONGEST_BAG + pace => self.limit(end),
            _ => 0,
        };
        let line = self.network.line_mut(id);
        line.advance(pace, limit);
        if line.moving {
            *self.energy += u64::from(line.power);
        }
    }

    /// Distance the front bag has to keep to the end of its line.
    fn limit(&self, end: LineEnd) -> i32 {
        if let LineEnd::Node(part) = end
            && self.layout.part(part).spec.kind.is_track()
        {
            return HALF;
        }
        self.overhang(end, LONGEST_BAG)
    }

    /// How far bags that already passed `end` still reach back over it.
    fn overhang(&self, end: LineEnd, reach: i32) -> i32 {
        targets(self.layout, end).map(|next| -self.room(next, reach)).max().unwrap_or(0).max(0)
    }

    /// Free length at the start of a line, negative while a bag still reaches out of it.
    /// Never looks further than `reach`, the longest a bag can be.
    fn room(&self, id: LineId, reach: i32) -> i32 {
        let line = self.network.line(id);
        if line.head().is_some() || line.length >= reach {
            return line.tail();
        }
        line.length - self.overhang(line.end, reach - line.length)
    }

    /// Gives the front bag to whatever is at the end of the line. False when it has to wait.
    fn hand_over(&mut self, id: LineId, pace: i32) -> bool {
        let line = self.network.line(id);
        let Some(head) = line.head().copied() else { return false };
        match line.end {
            LineEnd::Dead => false,
            LineEnd::Line(next) => {
                let free = self.room(next, LONGEST_BAG) >= 0;
                if free {
                    self.transfer(id, next, pace - head.gap);
                }
                free
            }
            LineEnd::Node(part) => match self.judge(part, id, head.bag, head.gap) {
                Verdict::Wait => false,
                Verdict::Pass(slot) => {
                    let next = self.layout.part(part).lines[slot];
                    self.transfer(id, next, pace - head.gap);
                    true
                }
                Verdict::Leave(result) => {
                    let cell = self.layout.part(part).spec.cell;
                    self.take_off(id);
                    self.leave(head.bag, cell, result);
                    true
                }
            },
        }
    }

    fn take_off(&mut self, id: LineId) {
        let line = self.network.line_mut(id);
        if let Some(head) = line.head() {
            let long = self.content.bag(self.bags.get(head.bag).kind).long;
            line.pop(long);
        }
    }

    /// Moves the front bag to the start of `next`, `ahead` units past it.
    fn transfer(&mut self, id: LineId, next: LineId, ahead: i32) {
        let Some(head) = self.network.line(id).head().copied() else { return };
        self.take_off(id);
        let long = self.content.bag(self.bags.get(head.bag).kind).long;
        let room = self.room(next, LONGEST_BAG);
        let line = self.network.line_mut(next);
        // A line that still has to move this tick takes the rest of the step itself.
        let front = if line.stepped == self.clock { ahead.min(room) } else { 0 };
        line.push(head.bag, head.length, front, long);
        line.from = id;
    }

    fn leave(&mut self, id: BagId, cell: Cell, result: Result<(), Loss>) {
        let bag = self.bags.remove(id);
        let now = self.flights.now;
        let flight = self.flights.get_mut(bag.flight);
        match result {
            Ok(()) => {
                let ticks = now - bag.born;
                flight.loaded += 1;
                flight.travel += u64::from(ticks);
                let (flight, kind, serial) = (bag.flight, bag.kind, bag.serial);
                self.events.push(Event::Delivered { flight, bag: kind, serial, cell, ticks });
                self.motions.push(Motion { cell, what: MotionKind::Loaded });
            }
            Err(reason) => {
                flight.lost += 1;
                self.events.push(Event::Lost { flight: bag.flight, reason, cell });
            }
        }
    }
}
