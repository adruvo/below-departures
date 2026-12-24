//! The turn of the day: tomorrow's flights go on the board, the airport closes, the report.

use std::collections::VecDeque;
use std::sync::Arc;

use crate::bag::BagId;
use crate::cause::{Gone, Holdups};
use crate::event::{Event, Loss};
use crate::flight::{Flight, Flights, GROUND_TICKS};
use crate::fuse::Fuse;
use crate::grid::Cell;
use crate::node::NodeState;
use crate::rng::Rng;
use crate::tip::Tip;
use crate::trouble::Trouble;
use crate::units::seconds;
use crate::world::{Time, World};

/// After the last plane left, bags that are still below get this long to reach lost and found.
const SWEEP_TICKS: u32 = seconds(12);

impl World {
    /// Puts tomorrow's flights on the board and draws new contracts.
    pub(crate) fn prepare_day(&mut self) {
        self.knowledge = None;
        self.flights.now = 0;
        self.flights.list.iter_mut().for_each(Flight::cancel);
        if let Some(Trouble::GateChange { flight, from, .. }) = self.trouble.take() {
            self.flights.get_mut(flight).stand = from;
        }
        self.schedule_all();
        self.trouble = self.draw_trouble();
        self.schedule_all();
        self.books.draw_offers(&self.content, self.seed);
    }

    pub(crate) fn begin_day(&mut self) {
        // What was ordered on the days before stands in the airport. The first day of a schedule
        // is judged from its empty hall, so there every order counts.
        if self.books.day > 1 {
            self.log.clear();
        }
        self.time = Time::Day;
        self.holdups = Holdups::default();
        self.heat.reset();
        self.fuse = Fuse::default();
        self.books.offers.clear();
        self.events.push(Event::DayStarted { day: self.books.day });
        self.pick_failing_belt();
        self.draw_gates();
    }

    /// Puts the flights of all signed contracts on the board.
    pub(crate) fn schedule_all(&mut self) {
        for signed in self.books.signed.clone() {
            self.schedule(&signed.contract);
        }
        self.settle_stands();
    }

    pub(crate) fn schedule(&mut self, contract: &str) {
        let content = Arc::clone(&self.content);
        let Some(contract) = content.contract(contract) else { return };
        for code in &contract.flights {
            if let Some(id) = content.flight_id(code) {
                self.flights.schedule(&content, id, self.seed, &self.books);
                self.help_flight(id);
                self.trouble_flight(id);
            }
        }
    }

    /// Sends flights back to the stand of their timetable while a new one is in their way. In the
    /// timetable everything fits, so this comes to an end.
    pub(crate) fn settle_stands(&mut self) {
        let content = Arc::clone(&self.content);
        let home = |id: u8| content.airport.flights[usize::from(id)].stand;
        let is_astray = |flights: &Flights| {
            let mut active = flights.active();
            active
                .find(|(id, f)| f.stand != home(*id) && !flights.fits(*id, f.stand))
                .map(|(id, _)| id)
        };
        while let Some(id) = is_astray(&self.flights) {
            self.flights.get_mut(id).stand = home(id);
            if self.is_gate_fixed(id) {
                self.trouble = None;
            }
        }
        self.leave_closed_gates();
    }

    /// A flight whose gate cannot be reached yet begins at the nearest one that can.
    fn leave_closed_gates(&mut self) {
        let cut_off = |world: &World, id: u8| {
            let flight = world.flights.get(id);
            flight.announced == 0 && !world.is_gate_fixed(id) && !world.is_reachable(flight.stand)
        };
        let ids: Vec<u8> = self.flights.active().map(|(id, _)| id).collect();
        for id in ids {
            if !cut_off(self, id) {
                continue;
            }
            let cell = |stand: u8| self.content.airport.stands[usize::from(stand)].cell;
            let from = cell(self.flights.get(id).stand);
            let nearest = (0..self.content.airport.stands.len() as u8)
                .filter(|stand| self.is_reachable(*stand) && self.flights.fits(id, *stand))
                .min_by_key(|stand| {
                    let to = cell(*stand);
                    (from.x.abs_diff(to.x) + from.y.abs_diff(to.y), *stand)
                });
            if let Some(stand) = nearest {
                self.flights.get_mut(id).stand = stand;
            }
        }
    }

    /// Decides in the morning where the flights with a late call leave from. They were on the board
    /// with a stand of their own, so one that suits is always left. The board does not show it
    /// before the call.
    pub(crate) fn draw_gates(&mut self) {
        let mut rng = Rng::stream(self.seed, &[7, u64::from(self.books.day)]);
        let mut late: Vec<u8> = self
            .flights
            .active()
            .filter(|(_, flight)| flight.announced > 0)
            .map(|(id, _)| id)
            .collect();
        rng.shuffle(&mut late);
        for id in late {
            let pier = self.content.pier_of(self.flights.get(id).stand);
            let mut free: Vec<u8> = pier
                .into_iter()
                .filter(|stand| self.is_reachable(*stand) && self.flights.fits(id, *stand))
                .collect();
            rng.shuffle(&mut free);
            if let Some(stand) = free.pop() {
                self.flights.get_mut(id).stand = stand;
            }
        }
    }

    /// Whether the ground below a stand belongs to the player.
    pub(crate) fn is_reachable(&self, stand: u8) -> bool {
        let opening = &self.content.airport.stands[usize::from(stand)];
        self.is_stand_built(stand) && self.layout.is_usable(opening.cell.step(opening.dir.back()))
    }

    pub(crate) fn is_day_over(&self) -> bool {
        let now = self.flights.now;
        if now >= self.day_ticks() {
            return true;
        }
        let last = self.flights.active().map(|(_, flight)| flight.close + GROUND_TICKS).max();
        last.is_none_or(|last| now > last && (self.bags.is_empty() || now >= last + SWEEP_TICKS))
    }

    /// Fog makes the day longer.
    fn day_ticks(&self) -> u32 {
        let fog = match self.trouble {
            Some(Trouble::Fog { delay, .. }) => delay,
            _ => 0,
        };
        self.content.day_ticks() + fog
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
            let bag = self.bags.remove(id);
            self.flights.get_mut(bag.flight).lost += 1;
            self.gone.push(Gone { bag, reason: Loss::LeftBehind, cell });
        }
        let first_new = self.events.len();
        self.report_gone();
        for event in &self.events[first_new..] {
            self.books.digest(&self.content, event);
        }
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
        let report = self.books.close_day(&self.content, &self.flights, tiles, slowest);
        let tip = Tip::find(self, &report);
        if let Some(report) = &mut self.books.report {
            report.tip = tip;
        }
        self.grow(&report);
        self.time = Time::Night;
        self.events.push(Event::DayEnded { day });
        if report.goal_reached {
            self.events.push(Event::GoalReached { day });
        }
        self.prepare_day();
    }
}
