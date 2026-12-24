//! The evening: everything the day has to say is counted, paid and written down.

use crate::books::Books;
use crate::books::medals::medals;
use crate::content::Content;
use crate::flight::Flights;
use crate::grid::Cell;
use crate::report::{Report, flight_reports};

impl Books {
    /// Closes the day: judges the contracts, pays rewards, writes the report.
    pub fn close_day(
        &mut self,
        content: &Content,
        flights: &Flights,
        tiles: u32,
        slowest: Option<(Cell, u32)>,
    ) -> Report {
        let mut today = std::mem::take(&mut self.today);
        crate::cause::sort(&mut today.damages);
        let flights = flight_reports(flights);
        let planned: u32 = flights.iter().map(|flight| flight.planned).sum();
        let contracts = self.judge_contracts(content, &flights);
        let on_time = today.delivered * 1000 / planned.max(1);
        let compact = today.delivered * 100 / tiles.max(1);
        let ticks = u64::from(crate::units::TICKS_PER_SECOND);
        let energy = (today.energy / ticks / u64::from(today.delivered.max(1))) as u32;
        let met = contracts.iter().filter(|contract| contract.met).count() as u32;
        let goal_reached = met >= content.airport.goal;
        let is_working = today.delivered * 10 >= planned * 9;
        let levels = medals(&content.airport.medals, on_time, compact, energy, is_working);
        // Medals are for the timetable as it is.
        let earned = if goal_reached && self.endless.growth == 0 { levels } else { [0; 3] };
        for (best, now) in self.medals.iter_mut().zip(earned) {
            *best = now.max(*best);
        }
        self.carried += today.delivered;
        let goal_is_new = goal_reached && !self.finished;
        self.finished |= goal_reached;
        let report = Report {
            day: self.day,
            planned,
            delivered: today.delivered,
            losses: today.losses,
            income: today.income,
            fines: today.fines,
            rewards: contracts.iter().map(|contract| contract.reward).sum(),
            flights,
            contracts,
            slowest,
            on_time,
            compact,
            energy,
            last: today.last,
            medals: earned,
            levels,
            goal_reached,
            goal_is_new,
            damages: today.damages,
            tip: None,
        };
        self.report = Some(report.clone());
        self.day += 1;
        report
    }
}
