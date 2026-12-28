//! How an effect begins, what it does while it lasts, and how it ends.

use crate::books::Books;
use crate::event::{Event, Stage};
use crate::grid::Cell;
use crate::incident::effect::{Active, CROWD_TICKS, Effect};
use crate::line::{Line, LineEnd, LineId, NO_LINE};
use crate::rng::Rng;
use crate::units::seconds;
use crate::world::{Time, World};

/// Bags that came down so long before a motor stops may still be on its belt.
const MOTOR_LEAD_TICKS: u32 = seconds(20);

impl World {
    /// The night before: it is on the board, and flights are planned with it from now on.
    pub(super) fn add_effect(&mut self, by: &str, effect: Effect) {
        let number = self.effects.last().map_or(0, |last| last.number + 1);
        self.effects.push(Active { by: by.to_owned(), number, effect });
    }

    /// Somebody has answered, by day or at night.
    pub(super) fn start_effect(&mut self, by: &str, mut effect: Effect) {
        if self.books.settle(&effect) {
            return;
        }
        if let Effect::Carry { cell, until, most, bags, .. } = &mut effect {
            *bags = self.lift_off(*cell, *most as usize, *until);
        }
        self.add_effect(by, effect.clone());
        if self.time == Time::Night {
            self.schedule_all();
            return;
        }
        if effect.changes_flights() {
            self.plan_flights_again();
        }
        if let Effect::OtherGate { flight, to, .. } = effect {
            self.flights.get_mut(flight).stand = to;
        }
        if let Effect::Rush { cell, .. } = effect {
            let line = self.line_at(cell);
            let dead: Vec<Cell> = self.failing().map(|(cell, ..)| cell).collect();
            for cell in dead {
                if self.line_at(cell) == line {
                    self.mend(cell);
                }
            }
        }
        if let Effect::Carry { cell, .. } | Effect::Rush { cell, .. } | Effect::Sit { cell, .. } =
            effect
        {
            self.tell(self.effects.len() - 1, Stage::Begins, cell);
        }
        self.pick_belts();
    }

    /// Changes the day of a flight that was just put on the board.
    pub(crate) fn trouble_flight(&mut self, id: u8) {
        let security = self.content.airport.security;
        for active in &self.effects {
            let mut parts = vec![5, u64::from(self.books.day), u64::from(id)];
            parts.extend((active.number > 0).then_some(u64::from(active.number)));
            let mut rng = Rng::stream(self.seed, &parts);
            active.effect.change(id, self.flights.get_mut(id), security, &mut rng);
        }
    }

    /// The flight whose stand is not for the player to choose today.
    pub fn is_gate_fixed(&self, id: u8) -> bool {
        self.effects.iter().any(|active| active.effect.moved_flight() == Some(id))
    }

    /// The tower takes back what it said about a flight, or about all of them.
    pub(crate) fn call_off_moves(&mut self, flight: Option<u8>) {
        let is_off = |active: &Active| {
            let moved = active.effect.moved_flight();
            moved.is_some() && (flight.is_none() || flight == moved)
        };
        let (off, left) = std::mem::take(&mut self.effects).into_iter().partition(is_off);
        self.effects = left;
        let off: Vec<Active> = off;
        self.incidents.retain(|incident| {
            incident.rings.is_some()
                || self.effects.iter().any(|active| active.by == incident.id)
                || !off.iter().any(|active| active.by == incident.id)
        });
    }

    /// Yesterday is over: every flight is back at its own gate.
    pub(crate) fn forget_incidents(&mut self) {
        self.incidents.clear();
        for active in std::mem::take(&mut self.effects).into_iter().rev() {
            if let Effect::OtherGate { flight, from, .. } = active.effect {
                self.flights.get_mut(flight).stand = from;
            }
        }
    }

    /// Where a flight leaves from on other days.
    pub(crate) fn usual_stand(&self, id: u8) -> u8 {
        let first = self.effects.iter().find_map(|active| match active.effect {
            Effect::OtherGate { flight, from, .. } if flight == id => Some(from),
            _ => None,
        });
        first.unwrap_or(self.flights.get(id).stand)
    }

    /// How much longer the airport stays open.
    pub(crate) fn delay(&self) -> u32 {
        let delay = |active: &Active| match active.effect {
            Effect::Later { delay, .. } => delay,
            _ => 0,
        };
        self.effects.iter().map(delay).sum()
    }

    /// The belts whose motor will give up begin to smoke. Each is one of those that most of the bags need
    /// while it stands still.
    pub(crate) fn pick_belts(&mut self) {
        for at in 0..self.effects.len() {
            let Active { number, effect: Effect::StopBelt { cell: None, at: from, until }, .. } =
                self.effects[at]
            else {
                continue;
            };
            if from < self.flights.now {
                // It was mended.
                continue;
            }
            let mut belts = self.busy_belts(from.saturating_sub(MOTOR_LEAD_TICKS), until);
            let mut parts = vec![6, u64::from(self.books.day)];
            parts.extend((number > 0).then_some(u64::from(number)));
            Rng::stream(self.seed, &parts).shuffle(&mut belts);
            let Some(cell) = belts.pop() else { continue };
            self.effects[at].effect = Effect::StopBelt { cell: Some(cell), at: from, until };
            self.tell(at, Stage::Soon, cell);
        }
    }

    /// Says when something begins and ends, and mends the motors in the end.
    pub(crate) fn watch_incidents(&mut self) {
        if self.incidents.is_empty() {
            return;
        }
        self.watch_questions();
        let now = self.flights.now;
        for at in 0..self.effects.len() {
            let (from, until) = match self.effects[at].effect {
                Effect::StopBelt { cell: Some(cell), at: from, until } => {
                    if now == from {
                        self.tell(at, Stage::Begins, cell);
                    } else if now >= until {
                        self.mend(cell);
                    }
                    continue;
                }
                Effect::Later { from, .. } => (from, None),
                Effect::CloseDesks { from, until, .. } | Effect::CloseRoad { from, until, .. } => {
                    (from, Some(until))
                }
                Effect::Crowd { at, bags, .. } => (at, Some(crowd_until(at, bags))),
                Effect::Carry { cell, until, .. }
                | Effect::Rush { cell, until }
                | Effect::Spare { cell, until }
                | Effect::Sit { cell, until } => {
                    if now == until {
                        self.tell(at, Stage::Ends, cell);
                    }
                    continue;
                }
                _ => continue,
            };
            let cell = self.place_of(&self.effects[at].effect).unwrap_or_default();
            if now == from {
                self.tell(at, Stage::Begins, cell);
            } else if Some(now) == until {
                self.tell(at, Stage::Ends, cell);
            }
        }
    }

    /// Where to look for it.
    pub fn place_of(&self, effect: &Effect) -> Option<Cell> {
        let airport = &self.content.airport;
        let hall = |hall: u8| airport.sources[usize::from(hall)].cell;
        match effect {
            Effect::OtherGate { to, .. } => Some(airport.stands[usize::from(*to)].cell),
            Effect::StopBelt { cell, .. } => *cell,
            Effect::CloseDesks { hall: closed, .. } => Some(hall(*closed)),
            Effect::CloseRoad { road, .. } => {
                let area = airport.tunnels[usize::from(*road)];
                Some(Cell::new(area.x + area.w / 2, area.y + area.h / 2))
            }
            Effect::Carry { cell, .. }
            | Effect::Rush { cell, .. }
            | Effect::Spare { cell, .. }
            | Effect::Sit { cell, .. } => Some(*cell),
            Effect::Crowd { flight, .. }
            | Effect::Fewer { flight, .. }
            | Effect::Sooner { flight, .. }
            | Effect::Bring { flight, .. } => Some(hall(self.flights.get(*flight).source)),
            _ => None,
        }
    }

    pub(super) fn is_effect_over(&self, effect: &Effect) -> bool {
        let now = self.flights.now;
        match effect {
            // Planes stay late for the whole day.
            Effect::Later { flight: None, .. } => false,
            Effect::Later { flight: Some(flight), .. }
            | Effect::OtherGate { flight, .. }
            | Effect::Bring { flight, .. } => now >= self.flights.get(*flight).close,
            // The night before nobody knows yet which belt it will be.
            Effect::StopBelt { cell, .. } => now > 0 && cell.is_none(),
            Effect::CloseDesks { until, .. } | Effect::CloseRoad { until, .. } => now >= *until,
            Effect::Crowd { at, bags, .. } => now >= crowd_until(*at, *bags),
            Effect::Carry { until, .. }
            | Effect::Rush { until, .. }
            | Effect::Spare { until, .. }
            | Effect::Power { until, .. }
            | Effect::Sit { until, .. } => now >= *until,
            Effect::Fewer { .. }
            | Effect::Sooner { .. }
            | Effect::Money { .. }
            | Effect::Stamps { .. }
            | Effect::Flag { .. } => true,
        }
    }

    /// The belt on `cell` has a new motor.
    pub(crate) fn mend(&mut self, mended: Cell) {
        for at in 0..self.effects.len() {
            if let Effect::StopBelt { cell, .. } = &mut self.effects[at].effect
                && *cell == Some(mended)
            {
                *cell = None;
                self.tell(at, Stage::Ends, mended);
            }
        }
    }

    /// Belts whose motor smokes or stands still, with the ticks at which it stops and runs again and the incident that does it.
    pub fn failing(&self) -> impl Iterator<Item = (Cell, u32, u32, &str)> {
        self.effects.iter().filter_map(|active| match active.effect {
            Effect::StopBelt { cell, at, until } => {
                cell.map(|cell| (cell, at, until, active.by.as_str()))
            }
            _ => None,
        })
    }

    pub(crate) fn is_failing(&self, cell: Cell) -> bool {
        self.failing().any(|(failing, ..)| failing == cell)
    }

    /// The lines that stand still because a motor is broken or has a day off, and where that is.
    pub(crate) fn stopped_lines(&self) -> Vec<(LineId, Cell)> {
        let broken = self.failing().filter(|(_, at, ..)| *at <= self.flights.now);
        let broken = broken.filter_map(|(cell, ..)| Some((self.line_at(cell)?, cell)));
        broken.chain(self.sat_on()).chain(self.still_lines()).collect()
    }

    /// The lines over a part that stands still all day, and those that end at one.
    pub(crate) fn still_lines(&self) -> Vec<(LineId, Cell)> {
        if self.layout.is_all_running() {
            return Vec::new();
        }
        let still = |line: &Line| {
            let end = match line.end {
                LineEnd::Node(part) => Some(self.layout.part(part).spec.cell),
                _ => None,
            };
            line.lanes
                .iter()
                .map(|lane| lane.cell)
                .chain(end)
                .find(|cell| self.layout.is_still(*cell))
        };
        self.network.iter().filter_map(|(id, line)| Some((id, still(line)?))).collect()
    }

    pub(super) fn line_at(&self, cell: Cell) -> Option<LineId> {
        let lines = &self.layout.part_at(cell)?.lines;
        lines.iter().copied().find(|line| *line != NO_LINE)
    }

    fn tell(&mut self, at: usize, stage: Stage, cell: Cell) {
        let Active { by, effect, .. } = self.effects[at].clone();
        self.events.push(Event::Incident { incident: by, effect, stage, cell });
    }
}

/// When the last one of a crowd has checked in.
const fn crowd_until(at: u32, bags: u32) -> u32 {
    at + bags * CROWD_TICKS
}

impl Books {
    /// Pays and notes what can be done at once. False when it takes a while.
    pub(crate) fn settle(&mut self, effect: &Effect) -> bool {
        match effect {
            Effect::Money { amount } => self.money = self.money.saturating_add_signed(*amount),
            Effect::Stamps { count } => self.earn_stamps(*count),
            Effect::Flag { flag } => {
                self.memory.flags.insert(flag.clone());
            }
            _ => return false,
        }
        true
    }
}
