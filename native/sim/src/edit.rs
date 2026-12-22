//! Changes of the floor plan. Each one is checked as a whole, applied as a whole, and leaves
//! the command that takes it back.

use std::collections::BTreeSet;

use crate::command::{Command, CommandError};
use crate::grid::Cell;
use crate::history::Direction;
use crate::network::Loose;
use crate::part::{Config, PartId, PartSpec};
use crate::rule::Condition;
use crate::world::World;

/// An edit that was checked: the parts that go and the ones that come.
#[derive(Clone, Debug, Default)]
pub struct EditPlan {
    pub gone: Vec<PartId>,
    pub new: Vec<PartSpec>,
    /// Money it costs, negative when money comes back.
    pub cost: i64,
}

impl World {
    pub fn check_edit(
        &self,
        remove: &[Cell],
        place: &[PartSpec],
    ) -> Result<EditPlan, CommandError> {
        let plan = self.plan_edit(remove, place)?;
        if plan.cost > i64::from(self.books.money) {
            return Err(CommandError::TooExpensive);
        }
        Ok(plan)
    }

    fn plan_edit(&self, remove: &[Cell], place: &[PartSpec]) -> Result<EditPlan, CommandError> {
        let mut gone: BTreeSet<PartId> = BTreeSet::new();
        for cell in remove {
            let id = self.layout.at(*cell).ok_or(CommandError::NothingThere)?;
            if self.layout.part(id).spec.kind.is_fixed() {
                return Err(CommandError::InTheWay);
            }
            gone.insert(id);
        }
        let mut new = Vec::with_capacity(place.len());
        let mut taken: BTreeSet<Cell> = BTreeSet::new();
        for spec in place {
            if spec.kind.is_fixed() || !self.books.parts.contains(&spec.kind) {
                return Err(CommandError::Locked);
            }
            if !self.is_valid_config(spec, &spec.config) {
                return Err(CommandError::WrongConfig);
            }
            if !spec.is_on_its_floor() {
                return Err(CommandError::NoGround);
            }
            for cell in spec.cells() {
                if !self.layout.is_usable(cell) {
                    return Err(CommandError::NoGround);
                }
                if !taken.insert(cell) {
                    return Err(CommandError::Overlap);
                }
            }
            // Drawing over a part that is already there changes nothing, unless it needs a new motor.
            let same = self
                .layout
                .at(spec.cell)
                .filter(|id| self.layout.part(*id).spec == *spec && !gone.contains(id))
                .filter(|_| !self.is_failing(spec.cell));
            if same.is_some() {
                continue;
            }
            for id in spec.cells().filter_map(|cell| self.layout.at(cell)) {
                if self.layout.part(id).spec.kind.is_fixed() {
                    return Err(CommandError::InTheWay);
                }
                gone.insert(id);
            }
            new.push(spec.clone());
        }
        let price = |spec: &PartSpec| i64::from(self.content.part(spec.kind).cost);
        let back: i64 = gone.iter().map(|id| price(&self.layout.part(*id).spec)).sum();
        let cost = new.iter().map(price).sum::<i64>() - back;
        Ok(EditPlan { gone: gone.into_iter().collect(), new, cost })
    }

    /// What an edit would cost, even if there is not enough money. 0 when it cannot be done.
    pub fn price(&self, remove: &[Cell], place: &[PartSpec]) -> i64 {
        self.plan_edit(remove, place).map_or(0, |plan| plan.cost)
    }

    pub(crate) fn check_config(&self, cell: Cell, config: &Config) -> Result<(), CommandError> {
        let part = self.layout.part_at(cell).ok_or(CommandError::NothingThere)?;
        if part.spec.kind.is_fixed() || !self.is_valid_config(&part.spec, config) {
            return Err(CommandError::WrongConfig);
        }
        Ok(())
    }

    fn is_valid_config(&self, spec: &PartSpec, config: &Config) -> bool {
        let known = match config {
            Config::Rule(rule) => match &rule.condition {
                Condition::Flight { flights } => {
                    flights.is_sorted_by(|a, b| a < b)
                        && flights.iter().all(|id| (*id as usize) < self.flights.list.len())
                }
                Condition::Airline { airline } => self.content.airlines.contains_key(airline),
                _ => true,
            },
            _ => true,
        };
        known && spec.accepts(config)
    }

    /// Performs a checked change of the plan and records its inverse.
    pub(crate) fn change_plan(&mut self, command: &Command, direction: Direction) {
        let inverse = match command {
            Command::Edit { remove, place } => match self.check_edit(remove, place) {
                Ok(plan) => self.edit(plan),
                Err(_) => return,
            },
            Command::Configure { cell, config } => {
                let Some(id) = self.layout.at(*cell) else { return };
                let spec = &mut self.layout.part_mut(id).spec;
                let before = std::mem::replace(&mut spec.config, config.clone());
                Command::Configure { cell: *cell, config: before }
            }
            Command::MoveFlight { flight, stand } => {
                let flight_state = self.flights.get_mut(*flight);
                let before = std::mem::replace(&mut flight_state.stand, *stand);
                Command::MoveFlight { flight: *flight, stand: before }
            }
            _ => return,
        };
        self.history.record(direction, inverse);
    }

    fn edit(&mut self, plan: EditPlan) -> Command {
        let old: Vec<PartSpec> =
            plan.gone.iter().map(|id| self.layout.part(*id).spec.clone()).collect();
        let cells: Vec<Cell> = old.iter().chain(&plan.new).flat_map(|spec| spec.cells()).collect();
        let mut loose = Loose::default();
        let around = self.layout.affected(&cells);
        self.network.dissolve(&mut self.layout, &around, &mut loose);
        for id in plan.gone {
            self.layout.remove(id);
        }
        // What was replaced comes back with undo; only new parts on free ground are removed.
        let covered: BTreeSet<Cell> = old.iter().flat_map(|spec| spec.cells()).collect();
        let remove = plan
            .new
            .iter()
            .filter(|spec| !spec.cells().any(|cell| covered.contains(&cell)))
            .map(|spec| spec.cell)
            .collect();
        for spec in plan.new {
            self.layout.place(spec);
        }
        let around = self.layout.affected(&cells);
        self.network.dissolve(&mut self.layout, &around, &mut loose);
        let homeless = self.network.assemble(&mut self.layout, &self.bags, &self.content, loose);
        self.send_back(homeless);
        cells.into_iter().for_each(|cell| self.mend(cell));
        self.books.money = (i64::from(self.books.money) - plan.cost) as u32;
        Command::Edit { remove, place: old }
    }
}
