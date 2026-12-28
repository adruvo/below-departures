//! Changes of the floor plan. Each one is checked as a whole, applied as a whole, and leaves
//! the command that takes it back.

use std::collections::BTreeSet;

use crate::command::{Command, CommandError};
use crate::gates::Berth;
use crate::grid::Cell;
use crate::history::Direction;
use crate::network::Loose;
use crate::part::{Config, PartId, PartKind, PartSpec};
use crate::rule::Condition;
use crate::world::{Time, World};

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
        if !self.is_repair() {
            return Ok(plan);
        }
        let mut machine = self.machine();
        for id in &plan.gone {
            machine.remove(&self.layout.part(*id).spec.cell);
        }
        machine.extend(plan.new.iter().map(|spec| (spec.cell, spec)));
        self.check_repair(&machine)?;
        Ok(plan)
    }

    /// The first field of these parts where something stands that cannot be built over.
    pub fn blocker(&self, place: &[PartSpec]) -> Option<Cell> {
        let is_fixed =
            |cell: &Cell| self.layout.part_at(*cell).is_some_and(|part| part.spec.kind.is_fixed());
        place.iter().flat_map(PartSpec::cells).find(is_fixed)
    }

    fn plan_edit(&self, remove: &[Cell], place: &[PartSpec]) -> Result<EditPlan, CommandError> {
        let mut gone: BTreeSet<PartId> = BTreeSet::new();
        for cell in remove {
            let id = self.layout.at(*cell).ok_or(CommandError::NothingThere)?;
            if self.layout.part(id).spec.kind.is_fixed() {
                return Err(CommandError::InTheWay);
            }
            gone.insert(id);
            gone.extend(self.partner_of(id));
        }
        let mut new = Vec::with_capacity(place.len());
        let mut taken: BTreeSet<Cell> = BTreeSet::new();
        for spec in place {
            if spec.kind.is_fixed() || !self.sells(spec.kind) || !self.knows_config(&spec.config) {
                return Err(CommandError::Locked);
            }
            if self.content.airport.rests.contains(&spec.kind) {
                return Err(CommandError::DayOff);
            }
            if !self.is_valid_config(spec, &spec.config) {
                return Err(CommandError::WrongConfig);
            }
            self.check_ground(spec)?;
            if !spec.cells().all(|cell| taken.insert(cell)) {
                return Err(CommandError::Overlap);
            }
            if spec.kind.is_station() && !has_partner(spec, place) {
                return Err(CommandError::NoPartner);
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
                let old = self.layout.part(id).spec.kind;
                if old.is_fixed() {
                    return Err(CommandError::InTheWay);
                }
                if old.is_track() && !spec.kind.is_track() && !gone.contains(&id) {
                    return Err(CommandError::CutsLoop);
                }
                gone.insert(id);
                gone.extend(self.partner_of(id));
            }
            new.push(spec.clone());
        }
        self.check_supply(&gone, &new)?;
        let is_sold = self.time == Time::Night || self.content.play.rules.sells_by_day;
        let old: Vec<PartKind> =
            gone.iter().map(|id| self.layout.part(*id).spec.kind).filter(|_| is_sold).collect();
        let kinds: BTreeSet<PartKind> =
            new.iter().map(|spec| spec.kind).chain(old.iter().copied()).collect();
        let cost = kinds.into_iter().map(|kind| {
            let less = old.iter().filter(|other| **other == kind).count();
            let kept = self.layout.count(kind) as usize - less;
            let more = new.iter().filter(|spec| spec.kind == kind).count();
            self.worth(kind, kept + more) - self.worth(kind, kept + less)
        });
        let cost = cost.sum();
        Ok(EditPlan { gone: gone.into_iter().collect(), new, cost })
    }

    /// Whether the floor below a part can carry it, whatever stands there now.
    pub(crate) fn check_ground(&self, spec: &PartSpec) -> Result<(), CommandError> {
        if !spec.is_on_its_floor() {
            return Err(CommandError::NoGround);
        }
        for cell in spec.cells() {
            if self.layout.is_tunnel(cell) {
                return Err(CommandError::Tunnel);
            }
            if self.layout.is_solid(cell) {
                return Err(CommandError::Pillar);
            }
            if self.layout.is_taped(cell) {
                return Err(CommandError::Taped);
            }
            if spec.kind.is_store() && self.layout.is_damp(cell) {
                return Err(CommandError::Damp);
            }
            if !self.layout.is_usable(cell) {
                return Err(CommandError::NoGround);
            }
            if spec.kind.is_tall() && self.layout.is_low(cell) {
                return Err(CommandError::TooLow);
            }
        }
        Ok(())
    }

    /// The other station of a cart.
    fn partner_of(&self, id: PartId) -> Option<PartId> {
        self.layout.part(id).spec.partner().and_then(|cell| self.layout.at(cell))
    }

    /// Parts of which there are only a few.
    fn check_supply(&self, gone: &BTreeSet<PartId>, new: &[PartSpec]) -> Result<(), CommandError> {
        let old = || gone.iter().map(|id| self.layout.part(*id).spec.kind);
        for kind in self.content.airport.most.keys() {
            let Some(most) = self.most(*kind) else { continue };
            let more = new.iter().filter(|spec| spec.kind == *kind).count() as u32;
            let less = old().filter(|other| other == kind).count() as u32;
            if more > less && self.layout.count(*kind) + more - less > most {
                return Err(CommandError::OnlyOne);
            }
        }
        Ok(())
    }

    /// What an edit would cost, even if there is not enough money. 0 when it cannot be done.
    pub fn price(&self, remove: &[Cell], place: &[PartSpec]) -> i64 {
        self.plan_edit(remove, place).map_or(0, |plan| plan.cost)
    }

    pub(crate) fn check_config(&self, cell: Cell, config: &Config) -> Result<(), CommandError> {
        let part = self.layout.part_at(cell).ok_or(CommandError::NothingThere)?;
        if part.spec.kind.is_fixed()
            || part.spec.kind.is_station()
            || !self.is_valid_config(&part.spec, config)
        {
            return Err(CommandError::WrongConfig);
        }
        if !self.knows_config(config) {
            return Err(CommandError::Locked);
        }
        if !self.is_repair() {
            return Ok(());
        }
        let changed = PartSpec { config: config.clone(), ..part.spec.clone() };
        let mut machine = self.machine();
        machine.insert(changed.cell, &changed);
        self.check_repair(&machine)
    }

    pub(crate) fn is_valid_config(&self, spec: &PartSpec, config: &Config) -> bool {
        let known = match config {
            Config::Rule(rule) => match &rule.condition {
                Condition::Flight { flights } => {
                    flights.is_sorted_by(|a, b| a < b)
                        && flights.iter().all(|id| (*id as usize) < self.flights.list.len())
                }
                Condition::Gate { gates } => {
                    gates.is_sorted_by(|a, b| a < b)
                        && gates.iter().all(|id| (*id as usize) < self.content.airport.stands.len())
                }
                Condition::Airline { airline } => self.content.airlines.contains_key(airline),
                _ => true,
            },
            Config::Hold(until) => self.can_wait_for(spec.cell, *until),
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
                self.layout.part_mut(id).node.forget_jam();
                self.network.watchers = self.layout.sorted_where(PartSpec::looks_around);
                Command::Configure { cell: *cell, config: before }
            }
            Command::MoveFlight { flight, stand } => {
                let flight_state = self.flights.get_mut(*flight);
                let before = std::mem::replace(&mut flight_state.stand, *stand);
                flight_state.berth = Berth::Chosen;
                Command::MoveFlight { flight: *flight, stand: before }
            }
            Command::Upstairs { stalls } => {
                let before = self.books.upstairs.clone();
                self.set_upstairs(stalls);
                Command::Upstairs { stalls: before }
            }
            _ => return,
        };
        self.history.record(direction, inverse);
        if self.time == Time::Day {
            self.note_mended();
        }
    }

    fn edit(&mut self, plan: EditPlan) -> Command {
        let old: Vec<PartSpec> =
            plan.gone.iter().map(|id| self.layout.part(*id).spec.clone()).collect();
        let cells: Vec<Cell> = old.iter().chain(&plan.new).flat_map(|spec| spec.cells()).collect();
        let mut loose = Loose::default();
        let around = self.layout.affected(&cells);
        self.network.dissolve(&mut self.layout, &around, &mut loose);
        let mut inside = Vec::new();
        for id in plan.gone {
            let part = self.layout.remove(id);
            inside.extend(part.node.inside());
        }
        let remove = plan.new.iter().map(|spec| spec.cell).collect();
        for spec in plan.new {
            self.layout.place(spec);
        }
        let around = self.layout.affected(&cells);
        self.network.dissolve(&mut self.layout, &around, &mut loose);
        let mut homeless =
            self.network.assemble(&mut self.layout, &self.bags, &self.content, loose);
        homeless.extend(inside);
        self.send_back(homeless);
        self.see_all_lines();
        cells.into_iter().for_each(|cell| self.mend(cell));
        self.books.money = (i64::from(self.books.money) - plan.cost) as u32;
        Command::Edit { remove, place: old }
    }
}

/// Stations nearer than this are quicker reached on a belt, and no rail is longer.
const CART_REACH: std::ops::RangeInclusive<u32> = 4..=100;

/// Whether the other station of a cart is built in the same edit, within reach, on this floor.
fn has_partner(spec: &PartSpec, place: &[PartSpec]) -> bool {
    let Some(cell) = spec.partner() else { return false };
    let apart = u32::from(cell.x.abs_diff(spec.cell.x)) + u32::from(cell.y.abs_diff(spec.cell.y));
    let fits = |other: &PartSpec| {
        other.cell == cell
            && other.kind.is_station()
            && other.kind != spec.kind
            && other.partner() == Some(spec.cell)
    };
    cell.is_upstairs() == spec.cell.is_upstairs()
        && CART_REACH.contains(&apart)
        && place.iter().any(fits)
}
