//! The turn of the day: tomorrow's flights go on the board, the airport closes, the report.

use std::sync::Arc;

use crate::event::{Event, Loss};
use crate::flight::{Flights, GROUND_TICKS};
use crate::grid::Cell;
use crate::part::PartId;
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

    pub(crate) fn close_day(&mut self) {
        let mut left = self.network.clear();
        left.extend(self.queues.iter_mut().flat_map(|queue| queue.drain(..)));
        let parts: Vec<PartId> = self.layout.iter().map(|(id, _)| id).collect();
        for id in parts {
            let node = std::mem::take(&mut self.layout.part_mut(id).node);
            left.extend(node.inside());
        }
        left.sort_unstable_by_key(|id| self.bags.get(*id).serial);
        for id in left {
            let bag = self.bags.remove(id);
            self.flights.get_mut(bag.flight).lost += 1;
            let event = Event::Lost {
                flight: bag.flight,
                reason: Loss::LeftBehind,
                cell: Cell::default(),
                kept: bag.kept,
            };
            self.books.digest(&self.content, &event);
            self.events.push(event);
        }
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
