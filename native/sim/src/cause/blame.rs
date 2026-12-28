//! What holds up a belt that stands: from the first bag on, along everything that is full, to the
//! place where nothing goes on.

use super::parts::{end_of, end_of_line, open_end};
use super::{Cause, Knowledge, Spot, Stop, state::stopped};
use crate::bag::{BagId, Held, Nature};
use crate::grid::Cell;
use crate::heat::SAMPLE_TICKS;
use crate::line::{Line, LineEnd, LineId, NO_LINE};
use crate::part::{IN_BACK, OUT_FRONT, OUT_LEFT, OUT_RIGHT, PartId, PartKind};
use crate::ring::Ring;
use crate::units::TILE;
use crate::world::World;

/// One in so many trays with a bag that does not belong there is enough to blame it.
const MANY: usize = 4;
/// Belts can run in a circle of their own.
const FAR_ENOUGH: usize = 64;
/// Between two parts so close together a queue at the second one reaches back to the first.
const SHORT: i32 = 4 * TILE;

/// Where to look next.
enum Look {
    Along(LineId),
    Found(Spot),
}

impl World {
    /// Books the time of all bags that stand still or wait upstairs on whatever holds them up.
    /// Every line, hall and machine is looked at once in [`SAMPLE_TICKS`], each tick some of them.
    pub(crate) fn watch_waits(&mut self) {
        let first = self.clock as usize % SAMPLE_TICKS;
        let lines = self.network.order.iter().skip(first).step_by(SAMPLE_TICKS);
        let standing: Vec<LineId> =
            lines.copied().filter(|id| self.network.line(*id).standing > 0).collect();
        let halls = (first..self.queues.len()).step_by(SAMPLE_TICKS);
        let keepers = self.network.keepers.iter().skip(first).step_by(SAMPLE_TICKS);
        let keepers: Vec<PartId> = keepers.copied().filter(|id| self.is_kept_back(*id)).collect();
        let refused = std::mem::take(&mut self.refused);
        let is_calm = halls.clone().all(|hall| self.queues[hall].is_empty()) && keepers.is_empty();
        if is_calm {
            halls.clone().for_each(|hall| self.holdups.hall(hall).clear());
        }
        if standing.is_empty() && refused.is_empty() && is_calm && first > 0 {
            return;
        }
        self.know();
        let mut stops: Vec<Stop> = Vec::new();
        for id in standing {
            self.watch_line(id, &mut stops);
        }
        stops.extend(refused.into_iter().map(|(bag, exit, ticks)| Stop {
            bag,
            spot: self.blame_exit(exit),
            ticks,
            upstairs: false,
        }));
        for hall in halls {
            self.watch_hall(hall, &mut stops);
        }
        for part in keepers {
            self.find_kept_back(part, &mut stops);
        }
        let now = self.flights.now;
        for Stop { bag, spot, ticks, upstairs } in stops {
            let flight = self.bags.get(bag).flight;
            // Behind a bar it loses nothing as long as its gate is shut anyway.
            if spot.cause == Cause::BarShut && self.flights.is_waiting(flight, 0) {
                continue;
            }
            self.holdups.note(spot, flight);
            // What holds up a bag that missed its plane long ago is not why it did.
            if !self.flights.is_late(self.bags.get(bag).flight) {
                self.bags.get_mut(bag).waits.add(spot, now, ticks, upstairs);
            }
        }
    }

    /// Bags that stand on a belt. Those in a rack are where they should be until their gate opens.
    fn watch_line(&mut self, id: LineId, stops: &mut Vec<Stop>) {
        let spot = self.blame(id);
        let line = self.network.line(id);
        let rack = line.rack.unwrap_or(line.length);
        let keeper = match line.end {
            LineEnd::Node(part) if line.rack.is_some() => Some(self.layout.part(part)),
            _ => None,
        };
        let (cell, lead) =
            keeper.map_or((Cell::default(), 0), |part| (part.spec.cell, part.spec.lead()));
        let is_due = |bag: BagId| {
            let bag = self.bags.get(bag);
            !(bag.read && self.flights.is_waiting(bag.flight, lead))
        };
        // Whoever stands behind a bag that waits for another gate cannot get past.
        let first = line.head().filter(|head| keeper.is_some() && !is_due(head.bag));
        let first = first.map(|head| self.bags.get(head.bag).flight);
        let mut inside = Vec::new();
        for (item, front) in line.fronts().take(line.standing) {
            let bag = item.bag;
            let stop = |spot: Spot| Stop { bag, spot, ticks: SAMPLE_TICKS as u32, upstairs: false };
            if front <= rack {
                stops.push(stop(spot));
            } else if !is_due(bag) {
                inside.push(bag);
            } else if let Some(flight) = first {
                stops.push(stop(Spot::new(Cause::RackMixed, cell).of(flight)));
            } else {
                stops.push(stop(spot));
            }
        }
        for bag in inside {
            let bag = self.bags.get_mut(bag);
            if bag.held.is_none_or(|held| held.cell != cell) {
                bag.held = Some(Held { cell, left: None });
                bag.waits.forget();
            }
        }
    }

    /// Bags upstairs. A queue that ran up while nothing could come down is still there when the way
    /// is free again: everybody in it, and who joins it later, waits for the same reason.
    fn watch_hall(&mut self, hall: usize, stops: &mut Vec<Stop>) {
        if self.queues[hall].is_empty() {
            self.holdups.hall(hall).clear();
            return;
        }
        let ticks = SAMPLE_TICKS as u32;
        let spot = self.blame_hall(hall);
        let is_stop = spot.cell != self.content.airport.sources[hall].cell;
        if is_stop {
            self.holdups.hall(hall).stop(spot, ticks);
        }
        let now = self.flights.now;
        for bag in &self.queues[hall] {
            let waited = now - self.bags.get(*bag).born;
            let reason = if is_stop { None } else { self.holdups.hall(hall).reason(waited) };
            let spot = reason.unwrap_or(spot);
            stops.push(Stop { bag: *bag, spot, ticks, upstairs: true });
        }
    }

    /// A machine has bags inside, and the belt behind it has no room.
    fn is_kept_back(&self, id: PartId) -> bool {
        let part = self.layout.part(id);
        let line = part.lines[OUT_FRONT];
        !part.node.stock.is_empty() && line != NO_LINE && self.is_full(line)
    }

    /// Bags inside such a machine that would come out if there was room.
    fn find_kept_back(&self, id: PartId, stops: &mut Vec<Stop>) {
        let part = self.layout.part(id);
        let is_store = part.spec.kind.is_store();
        let waits = |bag: &BagId| {
            let bag = self.bags.get(*bag);
            is_store && bag.read && self.flights.is_waiting(bag.flight, part.spec.lead())
        };
        let spot = self.blame(part.lines[OUT_FRONT]);
        let due = part.node.inside().filter(|bag| !waits(bag));
        let ticks = SAMPLE_TICKS as u32;
        stops.extend(due.map(|bag| Stop { bag, spot, ticks, upstairs: false }));
    }

    /// Why bags wait upstairs.
    fn blame_hall(&self, hall: usize) -> Spot {
        let line = self.source_line(hall);
        let cell = self.content.airport.sources[hall].cell;
        if line == NO_LINE {
            return Spot::new(Cause::HallCut, cell);
        }
        if self.network.line(line).standing > 0 {
            return self.blame(line);
        }
        Spot::new(Cause::TooSlow, cell)
    }

    /// The faults of the plan, looked up again after it changed.
    pub(crate) fn know(&mut self) {
        if self.knowledge.is_none() {
            self.knowledge = Some(self.follow_all());
        }
    }

    pub(crate) fn known(&self) -> Option<&Knowledge> {
        self.knowledge.as_ref()
    }

    /// Bags on loops whose plane has left. Without an exit of their own they ride for ever.
    pub fn missed_riders(&self) -> usize {
        let riders = self.network.rings.iter().flat_map(|ring| ring.trays.iter().flatten());
        riders.filter(|id| self.flights.is_late(self.bags.get(**id).flight)).count()
    }

    /// An exit had no room for a bag on a tray.
    fn blame_exit(&self, exit: LineId) -> Spot {
        let line = self.network.line(exit);
        if line.standing > 0 {
            return self.blame(exit);
        }
        Spot::new(Cause::ExitFull, line.lanes[0].cell)
    }

    /// What holds up the first bag of a line.
    pub(crate) fn blame(&self, id: LineId) -> Spot {
        let mut chain = vec![id];
        loop {
            let last = chain[chain.len() - 1];
            match self.look_ahead(last) {
                Look::Found(spot) => return spot,
                Look::Along(next) => match chain.iter().position(|line| *line == next) {
                    Some(first) => return self.name_circle(&chain[first..]),
                    None => chain.push(next),
                },
            }
        }
    }

    /// A circle is full of bags that nothing takes out of it: the mistake is where they should have left.
    fn fault_in(&self, lines: &[LineId]) -> Option<Spot> {
        let mut found: Vec<(Spot, u32)> = Vec::new();
        for id in lines {
            let Some(spot) = self.network.line(*id).head().and_then(|head| self.fault_of(head.bag))
            else {
                continue;
            };
            match found.iter_mut().find(|(known, _)| *known == spot) {
                Some((_, bags)) => *bags += 1,
                None => found.push((spot, 1)),
            }
        }
        let first = |spot: &Spot| std::cmp::Reverse(spot.cell);
        found.into_iter().max_by_key(|(spot, bags)| (*bags, first(spot))).map(|(spot, _)| spot)
    }

    /// Everybody waits for the next one. The sign belongs where bags of two belts meet and have only
    /// one to go on, else where they cross, and always at the same place.
    fn name_circle(&self, lines: &[LineId]) -> Spot {
        if let Some(fault) = self.fault_in(lines) {
            return fault;
        }
        let end = |id: &LineId| end_of(self.network.line(*id));
        let at = |id: &LineId| match self.network.line(*id).end {
            LineEnd::Node(part) => self.layout.part(part).spec.cell,
            _ => end(id),
        };
        let meets = |id: &LineId| match self.network.line(*id).end {
            LineEnd::Node(part) => match self.layout.part(part).spec.kind {
                kind if kind.is_belt() => 0,
                PartKind::Crossing => 1,
                _ => 2,
            },
            _ => 2,
        };
        let cell = lines.iter().map(|id| (meets(id), at(id))).min().map(|(_, cell)| cell);
        Spot::new(Cause::Circle, cell.expect("a circle has belts"))
    }

    fn look_ahead(&self, id: LineId) -> Look {
        let line = self.network.line(id);
        let here = |cause: Cause| Look::Found(Spot::new(cause, end_of(line)));
        if let Some((_, cell)) = self.stopped_lines().into_iter().find(|(line, _)| *line == id) {
            return Look::Found(Spot::new(stopped(&self.layout, cell), cell));
        }
        match line.end {
            LineEnd::Dead => self.look_at_dead_end(line),
            // The next belt is another kind, and it is the one that cannot take more.
            LineEnd::Line(next) => self.look_behind(next, self.network.line(next).lanes[0].cell),
            LineEnd::Node(part) => match line.head() {
                Some(head) => self.look_at_part(id, part, head.bag),
                // Nobody got as far as the place where two belts meet.
                None => match self.network.get(self.layout.part(part).lines[OUT_FRONT]) {
                    Some(_) if self.layout.part(part).spec.kind.is_belt() => {
                        let next = self.layout.part(part).lines[OUT_FRONT];
                        self.look_behind(next, self.layout.part(part).spec.cell)
                    }
                    _ => here(Cause::TooSlow),
                },
            },
        }
    }

    /// The bag at the end of the belt may be one that nobody wanted earlier on.
    fn look_at_dead_end(&self, line: &Line) -> Look {
        let fault = line.head().and_then(|head| self.fault_of(head.bag));
        let hole = Spot::new(Cause::DeadEnd, end_of_line(&self.layout, line));
        Look::Found(fault.unwrap_or(hole))
    }

    fn is_full(&self, id: LineId) -> bool {
        let line = self.network.line(id);
        line.standing > 0 && line.tail() < TILE
    }

    /// The last bag of a line stands still and is not quite on it yet.
    fn reaches_back(&self, id: LineId) -> bool {
        let line = self.network.line(id);
        line.standing > 0 && line.tail() < 0
    }

    /// Follows a line that is full, else blames the place in front of it.
    fn look_behind(&self, next: LineId, cell: Cell) -> Look {
        let line = self.network.line(next);
        // Nothing ever moves on again on a belt that leads nowhere.
        let is_stuck = line.end == LineEnd::Dead && line.standing > 0;
        // In a queue that creeps there is room for a bag now and then.
        let is_long = line.length <= SHORT || line.stands_along() * 2 > line.length;
        let creeps = line.standing > 0 && (is_long || line.tail() < TILE * 2);
        // The bit of a belt in front of a junction has no room for a bag of its own.
        let creeps = creeps || (line.items().is_empty() && line.length < TILE);
        if is_stuck || creeps {
            Look::Along(next)
        } else {
            Look::Found(Spot::new(Cause::TooSlow, cell))
        }
    }

    fn look_at_part(&self, from: LineId, id: PartId, bag: BagId) -> Look {
        let part = self.layout.part(id);
        let cell = part.spec.cell;
        let found = |cause: Cause| Look::Found(Spot::new(cause, cell));
        let out = |slot: usize| Some(part.lines[slot]).filter(|line| *line != NO_LINE);
        let behind = |slot: usize| match out(slot) {
            Some(line) => self.look_behind(line, cell),
            None => {
                let hole = Spot::new(Cause::DeadEnd, open_end(&part.spec));
                Look::Found(self.fault_of(bag).unwrap_or(hole))
            }
        };
        // A bag that is stuck half way out on the other side holds up this one as well.
        let either = |mine: usize, other: usize| match (behind(mine), out(other)) {
            (Look::Found(_), Some(line)) if self.reaches_back(line) => Look::Along(line),
            (look, _) => look,
        };
        match part.spec.kind {
            PartKind::Chute => self.look_at_gate(bag, cell),
            PartKind::Store => {
                let waits = self.bags.get(bag);
                if waits.read && self.flights.is_waiting(waits.flight, part.spec.lead()) {
                    Look::Found(Spot::new(Cause::RackFull, cell).of(waits.flight))
                } else {
                    behind(OUT_FRONT)
                }
            }
            PartKind::CartStart if self.is_way_closed(id) => found(Cause::RoadClosed),
            PartKind::CartStart => {
                let end = part.spec.partner().and_then(|cell| self.layout.part_at(cell));
                let line = end.map(|end| end.lines[OUT_FRONT]).filter(|line| *line != NO_LINE);
                line.map_or(found(Cause::DeadEnd), |line| self.look_behind(line, cell))
            }
            kind if kind.is_track() => self.look_at_ring(id, bag, cell),
            PartKind::Diverter => {
                let details = self.bags.get(bag);
                let side = part.spec.exit_side().0;
                let is_wanted = out(side).is_some()
                    && part.spec.rule().is_some_and(|rule| rule.matches(details, &self.flights));
                let (mine, other) = if is_wanted { (side, OUT_FRONT) } else { (OUT_FRONT, side) };
                either(mine, other)
            }
            PartKind::Crossing => {
                let side = part.spec.exit_side().0;
                let (mine, other) =
                    if part.lines[IN_BACK] == from { (OUT_FRONT, side) } else { (side, OUT_FRONT) };
                match either(mine, other) {
                    Look::Found(spot) if self.crosses_itself(id) => {
                        let is_here = (spot.cause, spot.cell) == (Cause::TooSlow, cell);
                        if is_here { found(Cause::CrossesItself) } else { Look::Found(spot) }
                    }
                    look => look,
                }
            }
            PartKind::HoldBar if !part.node.is_open() => found(Cause::BarShut),
            PartKind::Scanner | PartKind::BigScanner => {
                let side = part.spec.exit_side().0;
                let is_wanted =
                    out(side).is_some() && self.bags.get(bag).raises_alarm(self.nature_of(bag));
                behind(if is_wanted { side } else { OUT_FRONT })
            }
            PartKind::Splitter => {
                let full = [OUT_FRONT, OUT_LEFT, OUT_RIGHT].into_iter().filter_map(out);
                full.max_by_key(|line| self.network.line(*line).standing)
                    .map_or(found(Cause::DeadEnd), |line| self.look_behind(line, cell))
            }
            _ => behind(OUT_FRONT),
        }
    }

    /// Whether a belt comes back to a crossing that it left before: every bag needs it twice.
    fn crosses_itself(&self, crossing: PartId) -> bool {
        let outs = self.layout.part(crossing).lines[OUT_FRONT..].iter().copied();
        outs.filter(|line| *line != NO_LINE).any(|first| {
            let mut line = first;
            for _ in 0..FAR_ENOUGH {
                line = match self.network.line(line).end {
                    LineEnd::Node(part) if part == crossing => return true,
                    LineEnd::Node(part) => self.layout.part(part).lines[OUT_FRONT],
                    LineEnd::Line(next) => next,
                    LineEnd::Dead => return false,
                };
                if line == NO_LINE {
                    return false;
                }
            }
            false
        })
    }

    fn look_at_gate(&self, bag: BagId, cell: Cell) -> Look {
        if let Some(spot) = self.mistake_of(bag) {
            return Look::Found(spot);
        }
        let bag = self.bags.get(bag);
        Look::Found(if self.flights.is_late(bag.flight) {
            // It is in the way because it was late itself.
            let why = self.judge_late(bag);
            let flight = why.flights.first().copied();
            let is_theirs = matches!(why.cause, Cause::ShutGate | Cause::RackMixed);
            Spot { flight: flight.filter(|_| is_theirs), ..Spot::new(why.cause, why.place) }
        } else {
            Spot::new(Cause::ShutGate, cell).of(bag.flight)
        })
    }

    /// A full loop is somebody's fault: bags that ride round because nobody takes them off.
    fn look_at_ring(&self, station: PartId, bag: BagId, cell: Cell) -> Look {
        let long = self.nature_of(bag) == Nature::Long;
        let has = |ring: &&Ring| ring.tiles.iter().any(|tile| tile.part == station);
        let Some(ring) = self.network.rings.iter().find(has) else {
            let fault = self.fault_of(bag).unwrap_or(Spot::new(Cause::OpenRing, cell));
            return Look::Found(fault);
        };
        if long {
            return Look::Found(Spot::new(Cause::TooLong, cell));
        }
        let riders: Vec<BagId> = ring.trays.iter().flatten().copied().collect();
        let is_late = |id: &&BagId| self.flights.is_late(self.bags.get(**id).flight);
        let lost: Vec<Spot> = riders.iter().filter_map(|id| self.mistake_of(*id)).collect();
        if lost.len() * MANY >= ring.tiles.len() {
            return Look::Found(Spot::most_of(&lost));
        }
        let missed = riders.iter().filter(is_late).count();
        if missed * MANY >= ring.tiles.len() {
            return Look::Found(Spot::new(Cause::MissedBags, cell));
        }
        // Riders that were turned away at a full exit know what filled it.
        let now = self.flights.now;
        let turned: Vec<Spot> = riders
            .iter()
            .filter_map(|id| self.bags.get(*id).waits.latest(now, ring.tiles.len() as u32 * 4))
            .collect();
        if turned.len() * MANY >= ring.tiles.len() {
            return Look::Found(Spot::most_of(&turned));
        }
        Look::Found(Spot::new(Cause::RingFull, cell))
    }

    fn nature_of(&self, bag: BagId) -> Nature {
        self.content.bag(self.bags.get(bag).kind).nature
    }

    /// The mistake that this very bag ran into, also when others of its flight get through.
    fn mistake_of(&self, id: BagId) -> Option<Spot> {
        let fault = self.known()?.of_bag(self.bags.get(id)).filter(|fault| !fault.partial)?;
        Some(Spot::new(fault.cause, fault.cell))
    }

    /// The mistake in the plan that this bag suffers from, if it is about all bags of its flight.
    pub(crate) fn fault_of(&self, bag: BagId) -> Option<Spot> {
        let bag = self.bags.get(bag);
        let fault = self.known()?.of(bag.flight, bag.source)?;
        (!fault.partial).then_some(Spot::new(fault.cause, fault.cell))
    }
}
