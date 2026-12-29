//! What each part does with the bag that stands in front of it.

use super::{Flow, Verdict, WAYS_IN};
use crate::bag::{Bag, BagId, Nature, Screening};
use crate::event::{Event, Loss, Motion, MotionKind};
use crate::line::{LineEnd, LineId, NO_LINE};
use crate::node::{
    CARRY_OFF_TICKS, LIFT_TICKS, OPENING_TICKS, SCAN_TICKS, SECOND_LOOK_TICKS, SOFT_PUSHES,
    TOWER_BAGS,
};
use crate::part::{
    Config, IN_BACK, IN_LEFT, IN_RIGHT, OUT_FRONT, OUT_LEFT, OUT_RIGHT, PartId, PartKind, SLOTS,
    Side, Slot,
};
use crate::units::{HALF, LONGEST_BAG, TILE};

/// A bag this close to a merge counts as waiting for its turn.
const NEAR: i32 = HALF / 2;
/// Bags that wait for the preferred side keep this distance free.
const CLEARANCE: i32 = TILE;
const WAYS_OUT: [Slot; 3] = [OUT_FRONT, OUT_LEFT, OUT_RIGHT];

impl Flow<'_> {
    pub(super) fn judge(&mut self, part: PartId, from: LineId, bag: BagId, gap: i32) -> Verdict {
        match self.layout.part(part).spec.kind {
            PartKind::Crossing => self.judge_crossing(part, from),
            PartKind::Splitter => self.judge_splitter(part, bag),
            PartKind::Reader => {
                let verdict = self.pass_front(part);
                if matches!(verdict, Verdict::Pass(_)) {
                    self.bags.get_mut(bag).read = true;
                    self.note(part, MotionKind::Read);
                    self.rebook(part, bag);
                }
                verdict
            }
            PartKind::Diverter => self.judge_diverter(part, bag),
            PartKind::Scanner => self.judge_scanner(part, bag, gap),
            PartKind::BigScanner => self.judge_big_scanner(part, bag),
            PartKind::Tower => self.judge_tower(part, bag, gap),
            PartKind::CartStart | PartKind::GoodsLift => {
                if gap == 0 && self.has_place(part) {
                    Verdict::Stow
                } else {
                    Verdict::Wait
                }
            }
            PartKind::SecondLook => self.judge_second_look(part, bag, gap),
            PartKind::Store => self.judge_store(part, bag),
            PartKind::Chute => self.judge_chute(part, bag, gap),
            PartKind::LostFound => {
                let bag = self.bags.get(bag);
                let late = self.flights.is_late(bag.flight);
                Verdict::Leave(Err(if late { Loss::Late } else { Loss::GivenUp }))
            }
            PartKind::Lift => self.judge_lift(part, gap),
            PartKind::Spiral => {
                let verdict = self.pass_front(part);
                if matches!(verdict, Verdict::Pass(_)) {
                    self.saw_drop(bag, part);
                    if self.nature(bag) == Nature::Fragile {
                        self.harm(bag, part, Loss::Broken);
                    }
                }
                verdict
            }
            // Trays take the bags themselves, see `step_ring`.
            PartKind::SorterTrack
            | PartKind::SorterExit
            | PartKind::Source
            | PartKind::Hatch
            | PartKind::CartEnd => Verdict::Wait,
            PartKind::HoldBar => self.judge_bar(part),
            PartKind::FoilWrapper => self.judge_wrapper(part, bag, gap),
            PartKind::BoxMachine => self.judge_packer(part, bag, gap),
            PartKind::Belt | PartKind::FastBelt | PartKind::ExpressBelt => {
                self.judge_merge(part, from)
            }
        }
    }

    pub(super) fn note(&mut self, part: PartId, what: MotionKind) {
        let cell = self.layout.part(part).spec.cell;
        self.motions.push(Motion { cell, what });
    }

    pub(super) fn lane(&self, part: PartId, slot: Slot) -> Option<LineId> {
        Some(self.layout.part(part).lines[slot]).filter(|id| *id != NO_LINE)
    }

    /// No bag is still on its way through the middle of the part.
    fn is_clear(&self, part: PartId) -> bool {
        self.overhang(LineEnd::Node(part), LONGEST_BAG) == 0
    }

    pub(super) fn pass_front(&self, part: PartId) -> Verdict {
        if self.is_clear(part) { Verdict::Pass(OUT_FRONT) } else { Verdict::Wait }
    }

    /// Bags that turn off need a lane that moves, or room for all of them: a bag that stops
    /// half way would block everybody else.
    fn admits(&self, part: PartId, slot: Slot, length: i32) -> bool {
        self.lane(part, slot)
            .is_some_and(|id| self.network.line(id).moving || self.room(id, LONGEST_BAG) >= length)
    }

    fn slot_of(&self, part: PartId, from: LineId) -> Slot {
        (0..SLOTS).find(|slot| self.layout.part(part).lines[*slot] == from).unwrap_or(IN_BACK)
    }

    /// Distance of the front bag of another way in to the middle of the part.
    fn distance(&self, part: PartId, slot: Slot) -> Option<i32> {
        let line = self.lane(part, slot)?;
        self.network.line(line).head().map(|head| head.gap)
    }

    /// Whether the lane `mine` may go now, looking at who else waits.
    fn has_turn(&self, part: PartId, mine: Slot) -> bool {
        let state = self.layout.part(part);
        let preferred = match state.spec.config {
            Config::First(Some(Side::Back)) => Some(IN_BACK),
            Config::First(Some(Side::Left)) => Some(IN_LEFT),
            Config::First(Some(Side::Right)) => Some(IN_RIGHT),
            _ => None,
        };
        if let Some(first) = preferred.filter(|first| self.lane(part, *first).is_some()) {
            return mine == first
                || self.distance(part, first).is_none_or(|distance| distance > CLEARANCE);
        }
        let last = usize::from(state.node.turn);
        let waits = |slot: Slot| {
            slot != mine && self.distance(part, slot).is_some_and(|distance| distance <= NEAR)
        };
        // Round robin after the lane that went last.
        for step in 1..=WAYS_IN.len() {
            let slot = (last + step) % WAYS_IN.len();
            if slot == mine {
                return true;
            }
            if waits(slot) {
                return false;
            }
        }
        true
    }

    fn judge_merge(&mut self, part: PartId, from: LineId) -> Verdict {
        let mine = self.slot_of(part, from);
        if !self.is_clear(part) || !self.has_turn(part, mine) {
            return Verdict::Wait;
        }
        self.layout.part_mut(part).node.turn = mine as u8;
        Verdict::Pass(OUT_FRONT)
    }

    fn judge_crossing(&mut self, part: PartId, from: LineId) -> Verdict {
        let mine = self.slot_of(part, from);
        let out =
            if mine == IN_BACK { OUT_FRONT } else { self.layout.part(part).spec.exit_side().0 };
        if self.lane(part, out).is_none() {
            return Verdict::Wait;
        }
        if !self.is_clear(part) || !self.has_turn(part, mine) {
            return Verdict::Wait;
        }
        self.layout.part_mut(part).node.turn = mine as u8;
        Verdict::Pass(out)
    }

    fn judge_splitter(&mut self, part: PartId, bag: BagId) -> Verdict {
        if !self.is_clear(part) {
            return Verdict::Wait;
        }
        let length = self.bags.get(bag).length;
        let state = self.layout.part(part);
        let first = match state.spec.config {
            Config::First(Some(Side::Front)) => Some(OUT_FRONT),
            Config::First(Some(Side::Left)) => Some(OUT_LEFT),
            Config::First(Some(Side::Right)) => Some(OUT_RIGHT),
            _ => None,
        };
        let last = usize::from(state.node.turn);
        let rotation = (1..=WAYS_OUT.len()).map(|step| WAYS_OUT[(last + step) % WAYS_OUT.len()]);
        let choice = first
            .into_iter()
            .chain(rotation)
            .filter(|slot| *slot != OUT_FRONT || self.leads_on(part))
            .find(|slot| self.admits(part, *slot, length));
        let Some(slot) = choice else { return Verdict::Wait };
        self.layout.part_mut(part).node.turn = (slot - OUT_FRONT) as u8;
        let straight = slot == OUT_FRONT;
        self.note(part, if straight { MotionKind::Passed } else { MotionKind::Pushed });
        Verdict::Pass(slot)
    }

    /// Something takes the bags in front of the part.
    fn leads_on(&self, part: PartId) -> bool {
        self.layout.taker(self.layout.part(part).spec.exits()[0]).is_some()
    }

    fn judge_diverter(&mut self, part: PartId, bag: BagId) -> Verdict {
        if !self.is_clear(part) {
            return Verdict::Wait;
        }
        let spec = &self.layout.part(part).spec;
        let details = self.bags.get(bag);
        let side = spec.exit_side().0;
        let wanted = self.lane(part, side).is_some()
            && spec.rule().is_some_and(|rule| rule.matches(details, self.flights));
        let (wanted, may_go) = if spec.is_watching() {
            self.give_way(part, side, wanted, details.length)
        } else {
            (wanted, self.admits(part, if wanted { side } else { OUT_FRONT }, details.length))
        };
        if !may_go {
            return Verdict::Wait;
        }
        self.passers.note(spec.cell, details, self.flights);
        let slot = if wanted { side } else { OUT_FRONT };
        self.note(part, if wanted { MotionKind::Pushed } else { MotionKind::Passed });
        if wanted && self.push_bursts(bag, part) {
            return Verdict::Leave(Err(Loss::Burst));
        }
        Verdict::Pass(slot)
    }

    /// An arm pushes a bag. True when that was too much for it.
    pub(super) fn push_bursts(&mut self, id: BagId, part: PartId) -> bool {
        self.saw_push(id, part);
        let nature = self.nature(id);
        let bag = self.bags.get_mut(id);
        bag.pushes = bag.pushes.saturating_add(1);
        nature == Nature::Soft && bag.pushes > SOFT_PUSHES
    }

    pub(super) fn nature(&self, id: BagId) -> Nature {
        self.content.nature(self.bags.get(id))
    }

    /// Counts ticks while a bag stands in the middle. True once `needed` are over.
    pub(super) fn works(&mut self, part: PartId, needed: u32) -> bool {
        let node = &mut self.layout.part_mut(part).node;
        node.wait += 1;
        node.wait > needed
    }

    fn judge_scanner(&mut self, part: PartId, bag: BagId, gap: i32) -> Verdict {
        if gap > 0 {
            return Verdict::Wait;
        }
        if self.layout.part(part).node.wait == 0 {
            self.note(part, MotionKind::ScanStarted);
        }
        let length = self.bags.get(bag).length;
        let passes = if self.nature(bag) == Nature::Long { 2 } else { 1 };
        if !self.works(part, self.ease.at_scanners(SCAN_TICKS * passes)) {
            return Verdict::Wait;
        }
        let alarm = self.bags.get(bag).raises_alarm(self.nature(bag));
        let side = self.layout.part(part).spec.exit_side().0;
        let slot = if alarm && self.lane(part, side).is_some() { side } else { OUT_FRONT };
        if !self.is_clear(part) || !self.admits(part, slot, length) {
            return Verdict::Wait;
        }
        self.layout.part_mut(part).node.wait = 0;
        self.screen(part, bag, alarm);
        Verdict::Pass(slot)
    }

    /// The big one looks while the bag rides on.
    fn judge_big_scanner(&mut self, part: PartId, bag: BagId) -> Verdict {
        let alarm = self.bags.get(bag).raises_alarm(self.nature(bag));
        let side = self.layout.part(part).spec.exit_side().0;
        let slot = if alarm && self.lane(part, side).is_some() { side } else { OUT_FRONT };
        if !self.is_clear(part) || !self.admits(part, slot, self.bags.get(bag).length) {
            return Verdict::Wait;
        }
        self.screen(part, bag, alarm);
        Verdict::Pass(slot)
    }

    fn screen(&mut self, part: PartId, bag: BagId, alarm: bool) {
        self.bags.get_mut(bag).screening =
            if alarm { Screening::Suspicious } else { Screening::Cleared };
        self.note(part, if alarm { MotionKind::ScanAlarm } else { MotionKind::ScanCleared });
    }

    /// Bags whose gate is open ride straight through a tower, all others go up into it as long as
    /// it has room. With an order nobody rides past those who go first.
    fn judge_tower(&mut self, part: PartId, bag: BagId, gap: i32) -> Verdict {
        let lead = self.layout.part(part).spec.lead();
        let is_full = self.layout.part(part).node.stock.len() >= TOWER_BAGS;
        let is_box = self.bags.get(bag).is_box();
        let rides_on = is_box || (!self.must_wait(bag, lead) && !self.is_out_of_turn(part, bag));
        if (is_full || rides_on) && self.is_clear(part) {
            return Verdict::Pass(OUT_FRONT);
        }
        if gap == 0 && !is_box && self.has_place(part) { Verdict::Stow } else { Verdict::Wait }
    }

    fn judge_second_look(&mut self, part: PartId, bag: BagId, gap: i32) -> Verdict {
        if gap > 0 {
            return Verdict::Wait;
        }
        // One in three flagged bags has to be opened. The serial decides, so it is the same
        // in every replay.
        let details = self.bags.get(bag);
        let sealed = self.nature(bag) == Nature::Sealed;
        let opened = sealed || (details.flagged && details.serial.is_multiple_of(3));
        let wait = self.layout.part(part).node.wait;
        if wait == 0 {
            self.note(part, MotionKind::SecondLook);
        } else if opened && wait == SECOND_LOOK_TICKS {
            self.note(part, MotionKind::Opened);
            self.events.push(Event::Opened { cell: self.layout.part(part).spec.cell });
        }
        let needed = SECOND_LOOK_TICKS + u32::from(opened) * OPENING_TICKS;
        if !self.works(part, self.ease.at_scanners(needed)) || !self.is_clear(part) {
            return Verdict::Wait;
        }
        self.layout.part_mut(part).node.wait = 0;
        if sealed {
            return Verdict::Leave(Err(Loss::Incident));
        }
        self.bags.get_mut(bag).screening = Screening::Cleared;
        self.note(part, MotionKind::ScanCleared);
        Verdict::Pass(OUT_FRONT)
    }

    fn judge_lift(&mut self, part: PartId, gap: i32) -> Verdict {
        if gap > 0 {
            return Verdict::Wait;
        }
        if self.layout.part(part).node.wait == 0 {
            self.note(part, MotionKind::Lifted);
        }
        if !self.works(part, LIFT_TICKS) || !self.is_clear(part) {
            return Verdict::Wait;
        }
        self.layout.part_mut(part).node.wait = 0;
        Verdict::Pass(OUT_FRONT)
    }

    /// A store lets its first bag go when the chute of that bag is open. Bags without a known
    /// flight have nothing to wait for. Stores one behind the other are one long store: only the
    /// last of them holds bags back.
    fn judge_store(&mut self, part: PartId, bag: BagId) -> Verdict {
        let ahead = self.lane(part, OUT_FRONT);
        if ahead.is_some_and(|line| self.network.line(line).rack.is_some()) {
            return self.pass_front(part);
        }
        if self.must_wait(bag, self.layout.part(part).spec.lead()) {
            return Verdict::Wait;
        }
        let verdict = self.pass_front(part);
        if matches!(verdict, Verdict::Pass(_)) {
            self.note_left(bag);
            self.note(part, MotionKind::Released);
        }
        verdict
    }

    fn judge_chute(&mut self, part: PartId, bag: BagId, gap: i32) -> Verdict {
        let stand = match self.layout.part(part).spec.config {
            Config::Fixed(stand) => stand,
            _ => return Verdict::Wait,
        };
        let details = self.bags.get(bag);
        let refused = self.refusal(stand, details);
        if refused.is_none() {
            let open = self.flights.open_at(stand);
            let Some(open) = open else { return Verdict::Wait };
            self.layout.part_mut(part).node.wait = 0;
            let right = open == details.flight;
            return Verdict::Leave(if right { Ok(()) } else { Err(Loss::WrongPlane) });
        }
        if gap > 0 || !self.works(part, CARRY_OFF_TICKS) {
            return Verdict::Wait;
        }
        self.layout.part_mut(part).node.wait = 0;
        Verdict::Leave(refused.map_or(Ok(()), Err))
    }

    /// Why a chute will never load this bag, `None` when it does or may do so later.
    fn refusal(&self, stand: u8, bag: &Bag) -> Option<Loss> {
        let sealed = self.content.bag(bag.kind).nature == Nature::Sealed;
        if self.content.airport.security && !sealed && bag.screening != Screening::Cleared {
            return Some(Loss::Unscreened);
        }
        // An open chute is a hole in the wall: whatever slides in is loaded.
        if self.flights.open_at(stand).is_some() {
            return None;
        }
        if self.flights.is_late(bag.flight) {
            return Some(Loss::Late);
        }
        // Nobody can say yet that it is the wrong one.
        self.flights.known_gate(bag.flight)?;
        (self.flights.get(bag.flight).stand != stand).then_some(Loss::WrongChute)
    }
}
