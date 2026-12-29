//! One tick of moving bags. Lines move in network order, so whoever takes a bag has already
//! made room. At the end of its line a bag meets a [`LineEnd`]: another line, or a part that
//! decides (merge, diverter, scanner, chute...).

use crate::bag::{Bag, BagId, Bags, Harm, Nature};
use crate::cause::{Ease, Gone};
use crate::content::Content;
use crate::event::{Event, Loss, Motion, MotionKind};
use crate::flight::Flights;
use crate::grid::Cell;
use crate::heat::Heat;
use crate::incident::End;
use crate::layout::Layout;
use crate::line::{Item, LineEnd, LineId};
use crate::network::{Network, targets};

use crate::part::{IN_BACK, IN_LEFT, IN_RIGHT, PartId, PartKind, Slot};
use crate::preview::Passers;
use crate::ring::TRAY_TICKS;
use crate::units::{HALF, LONGEST_BAG};
use crate::wish::Wishes;

mod bar;
mod desk;
mod judge;
pub mod keep;
mod pack;
mod ring;
mod watch;
mod wrap;

const WAYS_IN: [Slot; 3] = [IN_BACK, IN_LEFT, IN_RIGHT];

pub struct Flow<'a> {
    pub network: &'a mut Network,
    pub layout: &'a mut Layout,
    pub bags: &'a mut Bags,
    pub flights: &'a mut Flights,
    pub content: &'a Content,
    pub events: &'a mut Vec<Event>,
    /// Bags that left without their plane.
    pub gone: &'a mut Vec<Gone>,
    /// Bags on trays that found their exit full, the exit, and the ticks of one more round.
    pub refused: &'a mut Vec<(BagId, LineId, u32)>,
    pub motions: &'a mut Vec<Motion>,
    /// Ticks since the run started, never reset.
    pub clock: u32,
    /// Energy used, in units of one tick.
    pub energy: &'a mut u64,
    pub heat: &'a mut Heat,
    pub passers: &'a mut Passers,
    pub(crate) ease: Ease,
    /// How hot the fuse is, 1000 blows it.
    pub warmth: u32,
    /// Lines with a broken motor, and where that is.
    pub stopped: Vec<(LineId, Cell)>,
    /// Carts that wait at a closed road.
    pub closed: Vec<PartId>,
    /// Lines that run twice as fast.
    pub rushed: Vec<LineId>,
    /// Lines on a wire of somebody else.
    pub spared: Vec<LineId>,
    pub wishes: &'a mut Wishes,
    /// Whether somebody upstairs finds a later plane for late bags.
    pub rebooks: bool,
}

/// What a part does with the bag in front of it.
enum Verdict {
    Wait,
    /// Through to this lane.
    Pass(Slot),
    /// Out of the airport below: loaded, lost or given up.
    Leave(Result<(), Loss>),
    /// Into the machine, off the belts.
    Stow,
}

impl Flow<'_> {
    pub fn step(&mut self) {
        // Asked once and not for each of some thousand lines: nearly always every motor runs.
        let is_whole = self.stopped.is_empty();
        for index in 0..self.network.order.len() {
            let id = self.network.order[index];
            if is_whole || self.stopped.iter().all(|(line, _)| *line != id) {
                self.step_line(id);
                if self.rushed.contains(&id) {
                    self.step_line(id);
                }
            } else {
                self.halt_line(id);
            }
        }
        if self.clock.is_multiple_of(TRAY_TICKS) {
            let is_running = self.layout.is_all_running();
            for index in 0..self.network.rings.len() {
                let mut tiles = self.network.rings[index].tiles.iter();
                if is_running || !tiles.any(|tile| self.layout.is_still(tile.cell)) {
                    self.step_ring(index);
                }
            }
        }
        let tile = self.content.part(PartKind::SorterTrack).energy;
        let rings: u32 = self.network.rings.iter().map(|ring| ring.draw(tile)).sum();
        *self.energy += u64::from(rings);
        self.step_keepers();
        self.step_watchers();
    }

    /// Somebody has carried them to their gate.
    pub fn hand_in(&mut self, bags: Vec<BagId>) {
        for id in bags {
            let flight = self.bags.get(id).flight;
            let stand = self.flights.get(flight).stand;
            let is_open = self.flights.open_at(stand) == Some(flight);
            let cell = self.content.airport.stands[usize::from(stand)].cell;
            self.leave(id, cell, if is_open { Ok(()) } else { Err(Loss::Late) });
        }
    }

    fn halt_line(&mut self, id: LineId) {
        let line = self.network.line_mut(id);
        line.stepped = self.clock;
        line.halt();
        line.watch();
    }

    fn step_line(&mut self, id: LineId) {
        let line = self.network.line_mut(id);
        line.stepped = self.clock;
        let pace = line.pace();
        let Some(head) = line.head() else {
            line.advance(pace, 0);
            line.watch();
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
        line.watch();
        if !self.spared.contains(&id) {
            *self.energy += u64::from(line.draw());
        }
        self.refuse_wide(id);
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
                Verdict::Stow => {
                    self.take_off(id);
                    self.stow(part, head.bag);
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

    /// A wide bag does not fit into a rack: somebody lifts it off where the rack begins.
    fn refuse_wide(&mut self, id: LineId) {
        let line = self.network.line_mut(id);
        let Some(rack) = line.rack.filter(|_| line.wide_bags > 0) else { return };
        let is_in_rack = |(item, front): &(Item, i32)| {
            matches!(item.nature, Nature::Wide | Nature::Bulky) && *front > rack
        };
        let Some(index) = line.fronts().position(|bag| is_in_rack(&bag)) else { return };
        let Some(item) = line.remove(index) else { return };
        let cell = line.lane_at(rack).cell;
        self.motions.push(Motion { cell, what: MotionKind::Harmed });
        self.leave(item.bag, cell, Err(Loss::TooWide));
    }

    /// Something spoils a bag. It goes on, and its plane will take it, but it counts as lost.
    fn harm(&mut self, id: BagId, part: PartId, reason: Loss) {
        let bag = self.bags.get_mut(id);
        if bag.harm.is_none() {
            let cell = self.layout.part(part).spec.cell;
            bag.harm = Some(Harm { reason, cell, at: self.flights.now });
            self.events.push(Event::Harmed { flight: bag.flight, reason, cell });
            self.motions.push(Motion { cell, what: MotionKind::Harmed });
        }
    }

    fn take_off(&mut self, id: LineId) {
        let line = self.network.line_mut(id);
        line.pop();
    }

    /// Moves the front bag to the start of `next`, `ahead` units past it.
    fn transfer(&mut self, id: LineId, next: LineId, ahead: i32) {
        let Some(head) = self.network.line(id).head().copied() else { return };
        self.take_off(id);
        let room = self.room(next, LONGEST_BAG);
        let line = self.network.line_mut(next);
        // A line that still has to move this tick takes the rest of the step itself.
        let front = if line.stepped == self.clock { ahead.min(room) } else { 0 };
        line.push(head.bag, head.length, front, head.nature);
        line.from = id;
        self.heat.count(self.layout, line);
        self.saw_line(head.bag, next);
    }

    fn leave(&mut self, id: BagId, cell: Cell, result: Result<(), Loss>) {
        for bag in self.bags.remove(id).unpacked() {
            self.part_with(bag, cell, result);
        }
    }

    /// One bag is not down here any more.
    fn part_with(&mut self, mut bag: Bag, cell: Cell, result: Result<(), Loss>) {
        let now = self.flights.now;
        let result = match bag.missed {
            Some(_) if result.is_ok() && bag.harm.is_none() => {
                self.motions.push(Motion { cell, what: MotionKind::Loaded });
                Err(Loss::Rebooked)
            }
            // The desk is no cheap way into lost and found.
            Some(_) if result == Err(Loss::GivenUp) => Err(Loss::Late),
            _ => result,
        };
        bag.flight = bag.home();
        let flight = self.flights.get_mut(bag.flight);
        // Whoever leads the one with the ribbon to the counter has done what it wanted.
        let is_kept = bag.marked && result == Err(Loss::GivenUp);
        let result = if is_kept { Ok(()) } else { result };
        match result.and(bag.harm.map_or(Ok(()), |harm| Err(harm.reason))) {
            Ok(()) => {
                let ticks = now - bag.born;
                flight.loaded += 1;
                flight.travel += u64::from(ticks);
                let (flight, kind, serial) = (bag.flight, bag.kind, bag.serial);
                self.events.push(Event::Delivered { flight, bag: kind, serial, cell, ticks });
                self.motions.push(Motion { cell, what: MotionKind::Loaded });
                if bag.marked {
                    let end = if is_kept { End::Kept } else { End::Home };
                    self.events.push(Event::Marked { flight, end, cell });
                }
                if !is_kept {
                    self.saw_boarding(&bag, cell);
                }
            }
            Err(reason) => {
                flight.lost += 1;
                if reason == Loss::Burst {
                    self.motions.push(Motion { cell, what: MotionKind::Harmed });
                }
                self.gone.push(Gone { bag, reason, cell });
            }
        }
    }
}
