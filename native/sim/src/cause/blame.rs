//! What holds up a belt that stands: from the first bag on, along everything that is full, to the
//! place where nothing goes on.

use super::{Cause, Knowledge, Spot};
use crate::bag::{BagId, Nature};
use crate::grid::Cell;
use crate::heat::SAMPLE_TICKS;
use crate::line::{Line, LineEnd, LineId, NO_LINE};
use crate::part::{IN_BACK, OUT_FRONT, OUT_LEFT, OUT_RIGHT, PartId, PartKind};
use crate::ring::Ring;
use crate::units::TILE;
use crate::world::World;

/// One in so many trays with a bag that does not belong there is enough to blame it.
const MANY: usize = 4;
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
        let queues = (first..self.queues.len()).step_by(SAMPLE_TICKS);
        let queues: Vec<usize> = queues.filter(|hall| !self.queues[*hall].is_empty()).collect();
        let keepers = self.network.keepers.iter().skip(first).step_by(SAMPLE_TICKS);
        let keepers: Vec<PartId> = keepers.copied().filter(|id| self.is_kept_back(*id)).collect();
        let refused = std::mem::take(&mut self.refused);
        let is_calm = queues.is_empty() && keepers.is_empty();
        if standing.is_empty() && refused.is_empty() && is_calm && first > 0 {
            return;
        }
        self.know();
        let mut held: Vec<(BagId, Spot, u32)> = Vec::new();
        for id in standing {
            let spot = self.blame(id);
            let line = self.network.line(id);
            // Bags in a rack are where they should be. Those in front of a full one are not.
            let rack = line.rack.unwrap_or(line.length);
            let waiting = line.fronts().take(line.standing).filter(|(_, front)| *front <= rack);
            held.extend(waiting.map(|(item, _)| (item.bag, spot, SAMPLE_TICKS as u32)));
        }
        held.extend(
            refused.into_iter().map(|(bag, exit, ticks)| (bag, self.blame_exit(exit), ticks)),
        );
        for hall in queues {
            let spot = self.blame_hall(hall);
            held.extend(self.queues[hall].iter().map(|id| (*id, spot, SAMPLE_TICKS as u32)));
        }
        for part in keepers {
            self.find_kept_back(part, &mut held);
        }
        let now = self.flights.now;
        for (id, spot, ticks) in held {
            // What holds up a bag that missed its plane long ago is not why it did.
            if !self.flights.is_late(self.bags.get(id).flight) {
                self.bags.get_mut(id).waits.add(spot, now, ticks);
            }
        }
    }

    /// A machine has bags inside, and the belt behind it has no room.
    fn is_kept_back(&self, id: PartId) -> bool {
        let part = self.layout.part(id);
        let line = part.lines[OUT_FRONT];
        !part.node.stock.is_empty() && line != NO_LINE && self.is_full(line)
    }

    /// Bags inside such a machine that would come out if there was room.
    fn find_kept_back(&self, id: PartId, held: &mut Vec<(BagId, Spot, u32)>) {
        let part = self.layout.part(id);
        let is_store = part.spec.kind.is_store();
        let waits = |bag: &BagId| {
            let bag = self.bags.get(*bag);
            is_store && bag.read && self.flights.is_waiting(bag.flight, part.spec.lead())
        };
        let spot = self.blame(part.lines[OUT_FRONT]);
        let due = part.node.inside().filter(|bag| !waits(bag));
        held.extend(due.map(|bag| (bag, spot, SAMPLE_TICKS as u32)));
    }

    /// Why bags wait upstairs.
    fn blame_hall(&self, hall: usize) -> Spot {
        let line = self.source_line(hall);
        let cell = self.content.airport.sources[hall].cell;
        if line == NO_LINE {
            return Spot { cause: Cause::HallCut, cell };
        }
        if self.network.line(line).standing > 0 {
            return self.blame(line);
        }
        Spot { cause: Cause::TooSlow, cell }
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
        Spot { cause: Cause::ExitFull, cell: line.lanes[0].cell }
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

    /// Everybody waits for the next one. The sign belongs where bags of two belts meet, and always
    /// at the same place.
    fn name_circle(&self, lines: &[LineId]) -> Spot {
        let end = |id: &LineId| end_of(self.network.line(*id));
        let at = |id: &LineId| match self.network.line(*id).end {
            LineEnd::Node(part) => self.layout.part(part).spec.cell,
            _ => end(id),
        };
        let is_crossing = |cell: &Cell| self.layout.kind_at(*cell) == Some(PartKind::Crossing);
        let cells = lines.iter().map(at);
        let cell = cells.min_by_key(|cell| (!is_crossing(cell), *cell));
        Spot { cause: Cause::Circle, cell: cell.expect("a circle has belts") }
    }

    fn look_ahead(&self, id: LineId) -> Look {
        let line = self.network.line(id);
        let here = |cause: Cause| Look::Found(Spot { cause, cell: end_of(line) });
        if id == self.stopped_line() {
            let cell = self.failing.map_or(end_of(line), |failing| failing.cell);
            return Look::Found(Spot { cause: Cause::Motor, cell });
        }
        match line.end {
            LineEnd::Dead => self.look_at_dead_end(line),
            LineEnd::Line(next) => self.look_behind(next, end_of(line)),
            LineEnd::Node(part) => match line.head() {
                Some(head) => self.look_at_part(id, part, head.bag),
                None => here(Cause::TooSlow),
            },
        }
    }

    /// The bag at the end of the belt may be one that nobody wanted earlier on.
    fn look_at_dead_end(&self, line: &Line) -> Look {
        let fault = line.head().and_then(|head| self.fault_of(head.bag));
        let cell = end_of(line);
        Look::Found(fault.unwrap_or(Spot { cause: Cause::DeadEnd, cell }))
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
        let is_short = line.length <= SHORT;
        let creeps = line.standing > 0 && (is_short || line.tail() < TILE * 2);
        if is_stuck || creeps {
            Look::Along(next)
        } else {
            Look::Found(Spot { cause: Cause::TooSlow, cell })
        }
    }

    fn look_at_part(&self, from: LineId, id: PartId, bag: BagId) -> Look {
        let part = self.layout.part(id);
        let cell = part.spec.cell;
        let found = |cause: Cause| Look::Found(Spot { cause, cell });
        let out = |slot: usize| Some(part.lines[slot]).filter(|line| *line != NO_LINE);
        let behind = |slot: usize| match out(slot) {
            Some(line) => self.look_behind(line, cell),
            None => Look::Found(self.fault_of(bag).unwrap_or(Spot { cause: Cause::DeadEnd, cell })),
        };
        // A bag that is stuck half way out on the other side holds up this one as well.
        let either = |mine: usize, other: usize| match (behind(mine), out(other)) {
            (Look::Found(_), Some(line)) if self.reaches_back(line) => Look::Along(line),
            (look, _) => look,
        };
        match part.spec.kind {
            PartKind::Chute => self.look_at_gate(bag, cell),
            PartKind::Store => {
                let keeps = self.bags.get(bag).read
                    && self.flights.is_waiting(self.bags.get(bag).flight, part.spec.lead());
                if keeps { found(Cause::RackFull) } else { behind(OUT_FRONT) }
            }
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
                either(mine, other)
            }
            PartKind::Splitter => {
                let full = [OUT_FRONT, OUT_LEFT, OUT_RIGHT].into_iter().filter_map(out);
                full.max_by_key(|line| self.network.line(*line).standing)
                    .map_or(found(Cause::DeadEnd), |line| self.look_behind(line, cell))
            }
            _ => behind(OUT_FRONT),
        }
    }

    fn look_at_gate(&self, bag: BagId, cell: Cell) -> Look {
        if let Some(spot) = self.mistake_of(bag) {
            return Look::Found(spot);
        }
        let bag = self.bags.get(bag);
        Look::Found(if self.flights.is_late(bag.flight) {
            // It is in the way because it was late itself.
            let why = self.judge_late(bag, cell);
            Spot { cause: why.cause, cell: why.place }
        } else {
            Spot { cause: Cause::TooEarly, cell }
        })
    }

    /// A full loop is somebody's fault: bags that ride round because nobody takes them off.
    fn look_at_ring(&self, station: PartId, bag: BagId, cell: Cell) -> Look {
        let long = self.content.bag(self.bags.get(bag).kind).nature == Nature::Long;
        let has = |ring: &&Ring| ring.tiles.iter().any(|tile| tile.part == station);
        let Some(ring) = self.network.rings.iter().find(has) else {
            let fault = self.fault_of(bag).unwrap_or(Spot { cause: Cause::OpenRing, cell });
            return Look::Found(fault);
        };
        if long {
            return Look::Found(Spot { cause: Cause::TooLong, cell });
        }
        let riders: Vec<BagId> = ring.trays.iter().flatten().copied().collect();
        let is_late = |id: &&BagId| self.flights.is_late(self.bags.get(**id).flight);
        let lost: Vec<Spot> = riders.iter().filter_map(|id| self.mistake_of(*id)).collect();
        if lost.len() * MANY >= ring.tiles.len() {
            return Look::Found(most_of(&lost));
        }
        let missed = riders.iter().filter(is_late).count();
        if missed * MANY >= ring.tiles.len() {
            return Look::Found(Spot { cause: Cause::MissedBags, cell });
        }
        // Riders that were turned away at a full exit know what filled it.
        let now = self.flights.now;
        let turned: Vec<Spot> = riders
            .iter()
            .filter_map(|id| self.bags.get(*id).waits.latest(now, ring.tiles.len() as u32 * 4))
            .collect();
        if turned.len() * MANY >= ring.tiles.len() {
            return Look::Found(most_of(&turned));
        }
        Look::Found(Spot { cause: Cause::RingFull, cell })
    }

    /// The mistake that this very bag ran into, also when others of its flight get through.
    fn mistake_of(&self, id: BagId) -> Option<Spot> {
        let fault = self.known()?.of_bag(self.bags.get(id)).filter(|fault| !fault.partial)?;
        Some(Spot { cause: fault.cause, cell: fault.cell })
    }

    /// The mistake in the plan that this bag suffers from, if it is about all bags of its flight.
    pub(crate) fn fault_of(&self, bag: BagId) -> Option<Spot> {
        let bag = self.bags.get(bag);
        let fault = self.known()?.of(bag.flight, bag.source)?;
        (!fault.partial).then_some(Spot { cause: fault.cause, cell: fault.cell })
    }
}

/// Where the front bag of a line stands.
fn end_of(line: &Line) -> Cell {
    line.lanes[line.lanes.len() - 1].cell
}

fn most_of(spots: &[Spot]) -> Spot {
    let count = |spot: &Spot| spots.iter().filter(|other| *other == spot).count();
    let most = spots.iter().max_by_key(|spot| (count(spot), std::cmp::Reverse(spot.cell)));
    *most.expect("only asked about some")
}
