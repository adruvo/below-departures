//! A machine on a board as a code: what is kept, sent to others and laid down again.

use std::collections::BTreeMap;

use crate::command::{Command, CommandError};
use crate::grid::Cell;
use crate::part::PartSpec;
use crate::share::Shared;
use crate::world::World;

impl World {
    /// The machine alone, the same code whether the day is over or not.
    pub fn solution(&self) -> Shared {
        // With the numbers of this airport, not with those of its own names.
        let mut shared = self.share().at_home(&self.content);
        if let Shared::Airport { gates, tomorrow, .. } = &mut shared {
            *tomorrow = None;
            gates.retain(|(code, stand)| {
                let flights = &self.content.airport.flights;
                flights.iter().any(|def| def.code == *code && def.stand != *stand)
            });
        }
        shared.with_names_used()
    }

    /// Puts the machine of a code in the place of what stands here, with the orders a player would give.
    /// Before the board opens only. Nothing is changed when it does not fit.
    pub fn lay(&mut self, solution: Shared) -> Result<(), CommandError> {
        if solution.airport() != self.content.airport.id {
            return Err(CommandError::NotOffered);
        }
        let solution = solution.at_home(&self.content);
        let Shared::Airport { gates, .. } = &solution else { return Err(CommandError::NotOffered) };
        let moves =
            gates.iter().filter_map(|(code, stand)| Some((self.content.flight_id(code)?, *stand)));
        let moves: Vec<(u8, u8)> = moves.collect();
        let parts = self.fit_parts(solution);
        self.lay_machine(parts, &moves)
    }

    /// The same for the parts and the flights that were sent to other gates.
    pub fn lay_machine(
        &mut self,
        parts: Vec<PartSpec>,
        moves: &[(u8, u8)],
    ) -> Result<(), CommandError> {
        let mut next = self.clone();
        // What stays is not laid again: it may be a part that is not for sale here.
        let now = self.machine();
        let is_new = |part: &PartSpec| now.get(&part.cell) != Some(&part);
        let wanted: BTreeMap<Cell, &PartSpec> =
            parts.iter().map(|part| (part.cell, part)).collect();
        let is_gone = |cell: &Cell| wanted.get(cell) != now.get(cell);
        let remove: Vec<Cell> = now.keys().copied().filter(is_gone).collect();
        let place: Vec<PartSpec> = parts.iter().filter(|part| is_new(part)).cloned().collect();
        if !(remove.is_empty() && place.is_empty()) {
            next.apply(Command::Edit { remove, place })?;
        }
        next.send_flights(moves)?;
        *self = next;
        Ok(())
    }

    /// Every flight to its gate, those in `moves` to that one. Two that change places need a third gate for
    /// a moment, as they do for a player.
    fn send_flights(&mut self, moves: &[(u8, u8)]) -> Result<(), CommandError> {
        let content = std::sync::Arc::clone(&self.content);
        let home = |flight: u8| content.airport.flights[usize::from(flight)].stand;
        let goal = |flight: u8| {
            let moved = moves.iter().find(|(moved, _)| *moved == flight);
            moved.map_or(home(flight), |(_, stand)| *stand)
        };
        let flights = 0..self.flights.list.len() as u8;
        let stands = 0..content.airport.stands.len() as u8;
        for _ in 0..=2 * flights.len() {
            let stand_of = |world: &Self, flight: u8| world.flights.list[usize::from(flight)].stand;
            let mut away =
                flights.clone().filter(|flight| stand_of(self, *flight) != goal(*flight));
            let Some(first) = away.clone().next() else { return Ok(()) };
            let order = |flight, stand| Command::MoveFlight { flight, stand };
            let straight = away.find(|flight| self.check(&order(*flight, goal(*flight))).is_ok());
            if let Some(flight) = straight {
                self.apply(order(flight, goal(flight)))?;
                continue;
            }
            let aside = stands.clone().find(|stand| {
                *stand != stand_of(self, first) && self.check(&order(first, *stand)).is_ok()
            });
            self.apply(order(first, aside.unwrap_or_else(|| goal(first))))?;
        }
        Err(CommandError::StandTaken)
    }
}
