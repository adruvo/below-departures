//! The turn of the day: tomorrow's flights go on the board, the airport closes, the report.

use std::collections::VecDeque;
use std::sync::Arc;

use crate::bag::BagId;
use crate::cause::{Gone, Holdups};
use crate::event::{Event, Loss};
use crate::flight::{Flight, GROUND_TICKS};
use crate::fuse::Fuse;
use crate::grid::Cell;
use crate::node::NodeState;
use crate::tip::Tip;
use crate::units::seconds;
use crate::wish::{Outcome, Wishes};
use crate::world::{Time, World};

/// After the last plane left, bags that are still below get this long to reach lost and found.
const SWEEP_TICKS: u32 = seconds(12);

impl World {
    /// Puts tomorrow's flights on the board and draws new contracts.
    pub(crate) fn prepare_day(&mut self) {
        self.plan_day(false);
    }

    /// `wants_news`: see [`crate::evening::diary::Diary::tonight`].
    pub(crate) fn plan_day(&mut self, wants_news: bool) {
        self.knowledge = None;
        self.flights.now = 0;
        self.flights.list.iter_mut().for_each(Flight::cancel);
        self.forget_incidents();
        self.turn_page(wants_news);
        self.schedule_all();
        self.draw_incidents();
        self.schedule_all();
        if self.books.diary.is_none() {
            self.books.draw_offers(&self.content, self.seed);
        }
    }

    pub(crate) fn begin_day(&mut self) {
        self.keep_morning();
        // What was ordered on the days before stands in the airport. The first day of a schedule
        // is judged from its empty hall, so there every order counts.
        if self.books.day > 1 {
            self.log.clear();
        }
        self.begin_incidents();
        self.time = Time::Day;
        self.holdups = Holdups::default();
        self.heat.reset();
        self.fuse = Fuse::default();
        self.wishes = Wishes::of(&self.content, &self.books.signed);
        self.close_letters();
        self.events.push(Event::DayStarted { day: self.books.day });
        self.pick_belts();
        self.draw_gates();
    }

    /// A quiet day after all.
    pub(crate) fn call_off_incidents(&mut self) {
        self.forget_incidents();
        self.schedule_all();
    }

    /// Puts the flights of all signed contracts on the board.
    pub(crate) fn schedule_all(&mut self) {
        for signed in self.books.signed.clone() {
            self.schedule(&signed.contract);
        }
        for guest in self.content.airport.guests.clone() {
            self.schedule_flight(&guest);
        }
        self.deal_gates();
        self.stand_in_line();
    }

    pub(crate) fn schedule(&mut self, contract: &str) {
        let content = Arc::clone(&self.content);
        let Some(contract) = content.contract(contract).filter(|one| content.flies(&one.id)) else {
            return;
        };
        contract.flights.iter().for_each(|code| self.schedule_flight(code));
    }

    pub(crate) fn schedule_flight(&mut self, code: &str) {
        let content = Arc::clone(&self.content);
        let Some(id) = content.flight_id(code) else { return };
        self.flights.schedule(&content, id, self.seed, &self.books);
        self.walk_upstairs(id);
        self.help_flight(id);
        self.trouble_flight(id);
    }

    pub(crate) fn is_day_over(&self) -> bool {
        let now = self.flights.now;
        let is_all_in = |flight: &Flight| flight.loaded as usize == flight.arrivals.len();
        let ends_now = self.content.play.rules.ends_with_last_bag
            && self.flights.active().all(|(_, flight)| is_all_in(flight));
        if now >= self.day_ticks() || ends_now {
            return true;
        }
        let last = self.flights.active().map(|(_, flight)| flight.close + GROUND_TICKS).max();
        last.is_none_or(|last| now > last && (self.bags.is_empty() || now >= last + SWEEP_TICKS))
    }

    fn day_ticks(&self) -> u32 {
        self.content.day_ticks() + self.delay()
    }

    /// Everything that is still below when the airport closes.
    fn collect_left(&mut self) {
        let mut left = self.places();
        self.network.clear();
        self.queues.iter_mut().for_each(VecDeque::clear);
        for id in self.layout.sorted_ids() {
            self.layout.part_mut(id).node = NodeState::default();
        }
        left.sort_unstable_by_key(|(id, _)| self.bags.get(*id).serial);
        for (id, cell) in left {
            for bag in self.bags.remove(id).unpacked() {
                self.flights.get_mut(bag.home()).lost += 1;
                self.gone.push(Gone { bag, reason: Loss::LeftBehind, cell });
            }
        }
        let first_new = self.events.len();
        self.report_gone();
        self.digest_events(first_new);
    }

    /// Where every bag is right now.
    pub(crate) fn places(&self) -> Vec<(BagId, Cell)> {
        let on_lines = self.network.iter().flat_map(|(_, line)| {
            line.fronts().map(|(item, front)| (item.bag, line.lane_at(front - 1).cell))
        });
        let on_trays = self.network.rings.iter().flat_map(|ring| {
            let trays = ring.tiles.iter().zip(&ring.trays);
            trays.filter_map(|(tile, tray)| tray.map(|bag| (bag, tile.cell)))
        });
        let inside = self
            .layout
            .iter()
            .flat_map(|(_, part)| part.node.inside().map(|bag| (bag, part.spec.cell)));
        let openings = self.content.airport.sources.iter();
        let upstairs = openings.zip(&self.queues);
        let upstairs =
            upstairs.flat_map(|(opening, queue)| queue.iter().map(|bag| (*bag, opening.cell)));
        on_lines.chain(on_trays).chain(inside).chain(upstairs).collect()
    }

    pub(crate) fn close_day(&mut self) {
        self.collect_left();
        let day = self.books.day;
        let slowest = self.heat.hottest(&self.layout);
        let tiles = self.tiles();
        let last = self.books.report.take().and_then(|report| report.tip);
        let report = self.books.close_day(&self.content, &self.flights, tiles, slowest);
        let tip = Tip::find(self, &report, last.as_ref());
        let wishes = self.close_wishes(&report);
        if let Some(report) = &mut self.books.report {
            report.tip = tip;
            for (contract, wish) in &wishes {
                let line = report.contracts.iter_mut().find(|line| line.contract == *contract);
                line.into_iter().for_each(|line| line.wish = Some(*wish));
            }
        }
        for (contract, _) in wishes.iter().filter(|(_, wish)| wish.outcome == Outcome::Kept) {
            self.please(contract);
        }
        self.take_gifts();
        let found = self.find_keepsakes(&report, &wishes);
        if let Some(report) = &mut self.books.report {
            report.found = found;
        }
        self.grow(&report);
        self.write_diary(&report);
        self.time = Time::Night;
        self.events.push(Event::DayEnded { day });
        if report.goal_reached {
            self.events.push(Event::GoalReached { day });
        }
        self.prepare_day();
    }
}
