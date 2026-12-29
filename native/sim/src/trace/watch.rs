//! Who writes the records. What happens to a bag is noted where it happens; how long it stands and
//! what it takes of the power is looked at line by line, each of them once in [`SAMPLE_TICKS`], in
//! the same tick as what holds them up.

use super::{LineKey, Mark, Place};
use crate::bag::{Bag, BagId, Bags};
use crate::flight::Flights;
use crate::flow::Flow;
use crate::grid::Cell;
use crate::heat::SAMPLE_TICKS;
use crate::layout::Layout;
use crate::line::{LaneRef, LineEnd, LineId, NO_LINE};
use crate::network::Network;
use crate::node::Stowed;
use crate::part::{OUT_FRONT, PartId, PartKind, SLOTS};
use crate::report::Report;
use crate::ring::Ring;
use crate::scenario::Ruleset;
use crate::units::SPEED_BELT;
use crate::wish::clock::Hall;
use crate::wish::judge::Boarding;
use crate::wish::{Progress, WishReport, Wishes};
use crate::world::World;

/// Power is shared by everybody on a belt; this keeps the small parts.
const PARTS: u64 = 1000;

/// Whoever puts a bag on a belt shows it to this.
pub(crate) struct Witness<'a> {
    pub layout: &'a Layout,
    pub network: &'a Network,
    pub bags: &'a mut Bags,
    pub flights: &'a Flights,
    pub wishes: &'a mut Wishes,
    pub rules: &'a Ruleset,
}

impl Witness<'_> {
    /// A bag is on this line now.
    pub(crate) fn line(&mut self, id: BagId, line: LineId) {
        let line = self.network.line(line);
        let (first, now) = (&line.lanes[0], self.flights.now);
        let start = &self.layout.part(first.part).spec;
        // The belt out of the hall has to carry everybody, and so has the one behind its reader.
        let is_belt = |lane: &LaneRef| self.layout.part(lane.part).spec.kind.is_belt();
        let is_free = !self.rules.counts_first_belt && self.is_first_reader(first.part);
        let is_way = !start.kind.is_fixed() && !is_free && line.lanes.iter().any(is_belt);
        let bag = self.bags.get_mut(id);
        if let Some(trace) = &mut bag.trace {
            if start.kind == PartKind::Source || start.kind == PartKind::Hatch {
                trace.down.get_or_insert(Mark { cell: start.cell, at: now });
            }
            let comes_out = start.kind.joins_floors() && first.slot == OUT_FRONT;
            if comes_out && start.cell.is_upstairs() {
                trace.sank.get_or_insert(Mark { cell: start.cell, at: now });
            }
            // A crossing takes the pace of what leads into it. That is nobody's belt.
            let is_run = line.speed > SPEED_BELT && line.lanes.iter().any(is_belt);
            let is_new = trace.enter(line.key(), is_run, now);
            let is_gate = |part: PartId| self.layout.part(part).spec.kind == PartKind::Chute;
            let ends_there = matches!(line.end, LineEnd::Node(part) if is_gate(part));
            if is_new && is_way && !ends_there {
                self.wishes.carry(line.key(), bag, self.flights);
            }
        }
        if self.wishes.has_strangers() && is_way {
            let others: Vec<BagId> = line.items().iter().map(|item| item.bag).collect();
            self.meet(id, &others, start.cell);
        }
    }

    /// Whether the belt that leads into this reader comes straight out of a hall.
    fn is_first_reader(&self, part: PartId) -> bool {
        let spec = &self.layout.part(part).spec;
        let feeder = (spec.kind == PartKind::Reader).then(|| self.layout.feeder(spec.entries()[0]));
        let Some((before, _)) = feeder.flatten() else { return false };
        let mut lines =
            self.layout.part(before).lines.iter().filter_map(|line| self.network.get(*line));
        lines.any(|line| self.layout.part(line.lanes[0].part).spec.kind.is_fixed())
    }

    /// A bag got on a loop.
    fn ring(&mut self, id: BagId, ring: &Ring, cell: Cell) {
        let bag = self.bags.get_mut(id);
        if let Some(trace) = &mut bag.trace {
            trace.board(cell, self.flights.now);
            // No lane has this number, so a loop is never taken for a belt that starts there.
            let key: LineKey = (ring.tiles[0].cell, SLOTS);
            if trace.enter(key, false, self.flights.now) {
                self.wishes.carry(key, bag, self.flights);
            }
        }
        if self.wishes.has_strangers() {
            let others: Vec<BagId> = ring.trays.iter().flatten().copied().collect();
            self.meet(id, &others, cell);
        }
    }

    /// Both remember it when one of them did not want to meet the other.
    fn meet(&mut self, id: BagId, others: &[BagId], cell: Cell) {
        let mark = Mark { cell, at: self.flights.now };
        let mine = self.bags.get(id).home();
        for other in others {
            let theirs = self.bags.get(*other).home();
            for (who, avoided, bag) in [(mine, theirs, id), (theirs, mine, *other)] {
                if self.wishes.avoids(who, avoided)
                    && let Some(trace) = &mut self.bags.get_mut(bag).trace
                {
                    trace.met.get_or_insert(mark);
                }
            }
        }
    }
}

impl Flow<'_> {
    fn witness(&mut self) -> Witness<'_> {
        Witness {
            layout: self.layout,
            network: self.network,
            bags: self.bags,
            flights: self.flights,
            wishes: self.wishes,
            rules: &self.content.play.rules,
        }
    }

    pub(crate) fn saw_line(&mut self, bag: BagId, line: LineId) {
        if !self.wishes.is_empty() {
            self.witness().line(bag, line);
        }
    }

    pub(crate) fn saw_push(&mut self, bag: BagId, part: PartId) {
        let mark = Mark { cell: self.layout.part(part).spec.cell, at: self.flights.now };
        if let Some(trace) = &mut self.bags.get_mut(bag).trace {
            trace.pushed.push(mark);
        }
    }

    pub(crate) fn saw_drop(&mut self, bag: BagId, part: PartId) {
        let mark = Mark { cell: self.layout.part(part).spec.cell, at: self.flights.now };
        if let Some(trace) = &mut self.bags.get_mut(bag).trace {
            trace.dropped.get_or_insert(mark);
        }
    }

    /// A bag got into a cart.
    pub(crate) fn saw_cart(&mut self, bag: BagId, part: PartId) {
        let spec = &self.layout.part(part).spec;
        let mark = Mark { cell: spec.cell, at: self.flights.now };
        let there = spec.partner().unwrap_or(spec.cell);
        let fields = spec.cell.x.abs_diff(there.x) + spec.cell.y.abs_diff(there.y);
        if let Some(trace) = &mut self.bags.get_mut(bag).trace {
            trace.ride.get_or_insert(mark);
            if trace.longest_ride < Some(fields.into()) {
                (trace.longest_ride, trace.far_from) = (Some(fields.into()), Some(mark));
            }
        }
    }

    /// A cart leaves with everything that got on.
    pub(crate) fn saw_departure(&mut self, load: &[Stowed], part: PartId) {
        if self.wishes.is_empty() {
            return;
        }
        let mark = Mark { cell: self.layout.part(part).spec.cell, at: self.flights.now };
        let bags: Vec<Bag> = load.iter().map(|one| self.bags.get(one.bag).clone()).collect();
        for stowed in load {
            let flight = self.bags.get(stowed.bag).home();
            let is_shared = bags.iter().any(|other| other.home() != flight);
            let Some(trace) = &mut self.bags.get_mut(stowed.bag).trace else { continue };
            if is_shared {
                trace.company.get_or_insert(mark);
            }
        }
    }

    /// A bag got on a tray here.
    pub(crate) fn saw_tray(&mut self, bag: BagId, ring: usize, tile: usize) {
        if self.wishes.is_empty() {
            return;
        }
        let ring = &self.network.rings[ring];
        let cell = ring.tiles[tile].cell;
        let mut witness = Witness {
            layout: self.layout,
            network: self.network,
            bags: self.bags,
            flights: self.flights,
            wishes: self.wishes,
            rules: &self.content.play.rules,
        };
        witness.ring(bag, ring, cell);
    }

    /// A tray with a bag comes by a place where bags get on.
    pub(crate) fn saw_pass(&mut self, bag: BagId, part: PartId) {
        if self.wishes.is_empty() {
            return;
        }
        let cell = self.layout.part(part).spec.cell;
        if let Some(trace) = &mut self.bags.get_mut(bag).trace {
            trace.pass(cell, self.flights.now);
        }
    }

    /// A bag is in its plane. Also those that nobody asked for may have been too early for somebody.
    pub(crate) fn saw_boarding(&mut self, bag: &Bag, gate: Cell) {
        if self.wishes.is_empty() {
            return;
        }
        let glass = &self.content.airport.glass;
        let has_glass = glass.iter().any(|cell| self.layout.at(*cell).is_some());
        let at = Boarding { gate, now: self.flights.now, has_glass };
        self.wishes.board(bag, at, self.flights);
    }
}

impl World {
    /// After the plan changed: whoever is on another line now without having moved.
    pub(crate) fn see_all_lines(&mut self) {
        if self.wishes.is_empty() {
            return;
        }
        let lines = self.network.iter();
        let places: Vec<(BagId, LineId)> = lines
            .flat_map(|(id, line)| line.items().iter().map(move |item| (item.bag, id)))
            .collect();
        places.into_iter().for_each(|(bag, line)| self.saw_line(bag, line));
    }

    pub(crate) fn saw_line(&mut self, bag: BagId, line: LineId) {
        if self.wishes.is_empty() {
            return;
        }
        let mut witness = Witness {
            layout: &self.layout,
            network: &self.network,
            bags: &mut self.bags,
            flights: &self.flights,
            wishes: &mut self.wishes,
            rules: &self.content.play.rules,
        };
        witness.line(bag, line);
    }

    /// The verdict on every wish of the day.
    pub(crate) fn close_wishes(&mut self, report: &Report) -> Vec<(String, WishReport)> {
        let is_met = |id: &str| report.contracts.iter().any(|one| one.contract == id && one.met);
        self.wishes.close(&self.flights, is_met)
    }

    /// How the wishes of the day stand right now.
    pub fn wish_progress(&self) -> Vec<Progress> {
        self.wishes.progress(&self.bags, &self.flights)
    }

    /// What the signed contracts wish for tomorrow, before the first bag is there.
    pub fn wishes_of_tomorrow(&self) -> Wishes {
        Wishes::of(&self.content, &self.books.signed)
    }

    /// Everything about the bags and the hall that takes time instead of happening at a place.
    /// `draw` is the power of this tick.
    pub(crate) fn watch_wishes(&mut self, draw: u32) {
        if self.wishes.is_empty() {
            return;
        }
        self.see_windows();
        if self.wishes.needs_time() {
            self.see_time_pass();
        }
        let mut wishes = std::mem::take(&mut self.wishes);
        wishes.watch_house(&self.layout, self.flights.now, draw, || self.hungriest());
        let is_dark = self.fuse.is_dark();
        let hall = Hall { layout: &self.layout, network: &self.network, bags: &self.bags, is_dark };
        wishes.watch_clock(&hall, self.flights.now, self.fuse.draw, || self.hungriest());
        self.wishes = wishes;
    }

    /// Who stands where, and what everybody takes of the power.
    fn see_time_pass(&mut self) {
        let first = self.clock as usize % SAMPLE_TICKS;
        for index in (first..self.network.order.len()).step_by(SAMPLE_TICKS) {
            self.see_line(self.network.order[index]);
        }
        for index in (first..self.network.rings.len()).step_by(SAMPLE_TICKS) {
            self.see_ring(index);
        }
        for index in (first..self.network.keepers.len()).step_by(SAMPLE_TICKS) {
            self.see_keeper(self.network.keepers[index]);
        }
    }

    /// Bags on glass, looked at every tick: at top speed they are over it in four.
    fn see_windows(&mut self) {
        let now = self.flights.now;
        let is_show = self.wishes.is_show(now);
        let Self { content, layout, network, bags, .. } = self;
        for cell in &content.airport.glass {
            let Some(part) = layout.part_at(*cell) else { continue };
            let mut on_glass: Vec<BagId> = Vec::new();
            for id in part.lines.iter().filter(|id| **id != NO_LINE) {
                let line = network.line(*id);
                let Some(lane) = line.lanes.iter().find(|lane| lane.cell == *cell) else {
                    continue;
                };
                let below =
                    line.fronts().skip_while(|(_, front)| *front > lane.start + lane.length);
                let here = below.take_while(|(_, front)| *front > lane.start);
                on_glass.extend(here.map(|(item, _)| item.bag));
            }
            if part.spec.kind.is_track() {
                let trays =
                    network.rings.iter().flat_map(|ring| ring.tiles.iter().zip(&ring.trays));
                on_glass.extend(
                    trays.filter(|(tile, _)| tile.cell == *cell).filter_map(|(_, bag)| *bag),
                );
            }
            for bag in on_glass {
                if let Some(trace) = &mut bags.get_mut(bag).trace {
                    let mark = Mark { cell: *cell, at: now };
                    trace.window.get_or_insert(mark);
                    if is_show {
                        trace.shown.get_or_insert(mark);
                    }
                }
            }
        }
    }

    fn see_line(&mut self, id: LineId) {
        let line = self.network.line(id);
        let (draw, count) = (line.draw(), line.items().len());
        // When it is dark everything stands, whatever the belts did last.
        let is_dark = self.fuse.is_dark();
        let standing = if is_dark { count } else { line.standing };
        let share = if is_dark { 0 } else { share(draw, count) };
        let now = self.flights.now;
        for (index, (item, front)) in line.fronts().enumerate() {
            if index >= standing && share == 0 {
                break;
            }
            let bag = self.bags.get_mut(item.bag);
            let Some(trace) = &mut bag.trace else { continue };
            if index < standing {
                let lane = line.lane_at(front - 1);
                let warm = self.layout.is_warm(lane.cell);
                let place = Place { cell: lane.cell, offset: front - lane.start, warm };
                trace.stand(place, bag.waits.latest(now, 0), now);
            }
            self.wishes.draw(bag, line.key().0, share);
        }
    }

    fn see_ring(&mut self, index: usize) {
        if self.fuse.is_dark() {
            return;
        }
        let ring = &self.network.rings[index];
        let draw = ring.draw(self.content.part(PartKind::SorterTrack).energy);
        let share = share(draw, ring.load());
        let cell = ring.tiles[0].cell;
        for id in ring.trays.iter().flatten() {
            self.wishes.draw(self.bags.get_mut(*id), cell, share);
        }
    }

    /// Bags inside machines. Those on a platform or in a tower stand; carts and lifts under way
    /// do not.
    fn see_keeper(&mut self, id: PartId) {
        let part = self.layout.part(id);
        let (kind, cell) = (part.spec.kind, part.spec.cell);
        let now = self.flights.now;
        let is_lifted = kind == PartKind::GoodsLift && part.node.away > 0;
        let warm = kind == PartKind::Tower || self.layout.is_warm(cell);
        for stowed in part.node.stock.iter().filter(|_| !is_lifted) {
            let bag = self.bags.get_mut(stowed.bag);
            if let Some(trace) = &mut bag.trace {
                trace.stand(Place { cell, offset: 0, warm }, bag.waits.latest(now, 0), now);
            }
        }
        if self.fuse.is_dark() {
            return;
        }
        let share = share(self.content.part(kind).energy, part.node.inside().count());
        for id in part.node.inside() {
            self.wishes.draw(self.bags.get_mut(id), cell, share);
        }
    }
}

/// What each of so many bags takes of so much power until it is looked at again.
fn share(draw: u32, bags: usize) -> u64 {
    u64::from(draw) * SAMPLE_TICKS as u64 * PARTS / (bags as u64).max(1)
}
