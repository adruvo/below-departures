//! The turn of the day: tomorrow's flights go on the board, the airport closes, the report.

use std::sync::Arc;

use crate::event::{Event, Loss};
use crate::flight::{Flights, GROUND_TICKS};
use crate::grid::Cell;
use crate::node::NodeState;
use crate::part::PartId;
use crate::tip::Tip;
use crate::trouble::Trouble;
use crate::units::seconds;
use crate::world::{Time, World};

/// After the last plane left, bags that are still below get this long to reach lost and found.
const SWEEP_TICKS: u32 = seconds(12);

impl World {
    /// Puts tomorrow's flights on the board and draws new contracts.
    pub(crate) fn prepare_day(&mut self) {
        self.flights.now = 0;
        self.flights.list.iter_mut().for_each(|flight| flight.active = false);
        if let Some(Trouble::GateChange { flight, from, .. }) = self.trouble.take() {
            self.flights.get_mut(flight).stand = from;
        }
        self.schedule_all();
        self.trouble = self.draw_trouble();
        self.schedule_all();
        self.books.draw_offers(&self.content, self.seed);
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
                self.flights.schedule(&content, id, self.seed, self.books.day);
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

    pub(crate) fn close_day(&mut self) {
        let mut left = self.network.clear();
        left.extend(self.queues.iter_mut().flat_map(|queue| queue.drain(..)));
        left.sort_unstable_by_key(|id| self.bags.get(*id).serial);
        for id in left {
            let bag = self.bags.remove(id);
            self.flights.get_mut(bag.flight).lost += 1;
            let event =
                Event::Lost { flight: bag.flight, reason: Loss::LeftBehind, cell: Cell::default() };
            self.books.digest(&self.content, &event);
            self.events.push(event);
        }
        let parts: Vec<PartId> = self.layout.iter().map(|(id, _)| id).collect();
        for id in parts {
            self.layout.part_mut(id).node = NodeState::default();
        }
        let day = self.books.day;
        let slowest = self.heat.hottest(&self.layout);
        let tiles = self.tiles();
        let report = self.books.close_day(&self.content, &self.flights, tiles, slowest);
        let tip = Tip::find(self, &report);
        if let Some(report) = &mut self.books.report {
            report.tip = tip;
        }
        self.time = Time::Night;
        self.events.push(Event::DayEnded { day });
        if report.goal_reached {
            self.events.push(Event::GoalReached { day });
        }
        self.prepare_day();
    }
}
