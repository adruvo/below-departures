//! The small changes the bot tries.

mod ways;

use std::collections::BTreeMap;

use sim::bag::BagKind;
use sim::grid::{Cell, Dir};
use sim::part::{Config, PartKind, PartSpec, Side};
use sim::planner;
use sim::rng::Rng;
use sim::rule::{Condition, Rule, Status, TravelClass};
use sim::scenario::Ruleset;
use sim::world::World;

use crate::boards::table::{Machine, Table};

const DIRS: [Dir; 4] = [Dir::North, Dir::East, Dir::South, Dir::West];
/// Seconds before the gate opens.
const LEADS: [u32; 8] = [0, 3, 5, 8, 10, 15, 20, 30];

struct Plan<'a> {
    table: &'a Table,
    parts: BTreeMap<Cell, PartSpec>,
}

/// The machine after one to three changes.
pub(super) fn changed(table: &Table, machine: &Machine, rng: &mut Rng) -> Machine {
    let parts = machine.parts.iter().map(|part| (part.cell, part.clone())).collect();
    let mut plan = Plan { table, parts };
    let mut gates = machine.gates.clone();
    let rules = &table.content().play.rules;
    let moves_gates = rules.orders.contains(&sim::command::OrderKind::MoveFlight);
    for _ in 0..1 + rng.below(3) {
        match rng.below(100) {
            0..30 => plan.lay_a_way(rng),
            30..45 => plan.take_away(rng),
            45..60 => plan.change_speed(rng),
            60..72 => plan.put_a_machine(rng),
            72..84 => plan.set(rng),
            84..92 => plan.turn(rng),
            92..96 if moves_gates => move_a_gate(table, &mut gates, rng),
            96..98 => plan.move_a_station(rng),
            _ => plan.shift(rng),
        }
    }
    if rng.percent(60) && !is_repair(rules) {
        plan.prune();
    }
    Machine { parts: plan.parts.into_values().collect(), gates }
}

fn is_repair(rules: &Ruleset) -> bool {
    rules.keeps_machine || rules.most_changes.is_some()
}

fn move_a_gate(table: &Table, gates: &mut Vec<(u8, u8)>, rng: &mut Rng) {
    let airport = &table.content().airport;
    let flight = rng.below(airport.flights.len() as u32) as u8;
    gates.retain(|(other, _)| *other != flight);
    if rng.percent(75) {
        gates.push((flight, rng.below(airport.stands.len() as u32) as u8));
    }
    rng.shuffle(gates);
}

impl Plan<'_> {
    fn world(&self) -> &World {
        &self.table.empty
    }

    fn any<'a>(&'a self, rng: &mut Rng, fits: impl Fn(&PartSpec) -> bool) -> Option<&'a PartSpec> {
        let fitting: Vec<&PartSpec> = self.parts.values().filter(|part| fits(part)).collect();
        if fitting.is_empty() {
            None
        } else {
            Some(fitting[rng.below(fitting.len() as u32) as usize])
        }
    }

    fn belts(&self) -> Vec<PartKind> {
        let known = &self.table.content().airport.parts;
        known.iter().copied().filter(|kind| kind.is_belt()).collect()
    }

    fn free_cell(&self, rng: &mut Rng) -> Cell {
        let (width, height) = self.world().layout.size();
        let cell = Cell::new(rng.below(width as u32) as i16, rng.below(height as u32) as i16);
        let is_up = self.world().layout.floors() > 1 && rng.percent(50);
        if is_up { cell.other_floor() } else { cell }
    }

    /// The part on a field, wherever it begins.
    fn over(&self, cell: Cell) -> Option<Cell> {
        if self.parts.contains_key(&cell) {
            return Some(cell);
        }
        let big = |part: &&PartSpec| part.kind.size() != (1, 1) || part.kind.joins_floors();
        let mut around = self.parts.values().filter(big);
        around.find(|part| part.cells().any(|other| other == cell)).map(|part| part.cell)
    }

    fn put(&mut self, spec: PartSpec) {
        let fits = spec.cells().all(|cell| {
            let layout = &self.world().layout;
            let is_fixed = layout.kind_at(cell).is_some_and(|kind| kind.is_fixed());
            layout.is_usable(cell) && !layout.is_tunnel(cell) && !is_fixed
        });
        if !fits {
            return;
        }
        for cell in spec.cells() {
            while let Some(old) = self.over(cell) {
                self.drop(old);
            }
        }
        self.parts.insert(spec.cell, spec);
    }

    fn drop(&mut self, cell: Cell) {
        if let Some(gone) = self.parts.remove(&cell)
            && let Some(other) = gone.partner()
        {
            self.parts.remove(&other);
        }
    }

    fn take_away(&mut self, rng: &mut Rng) {
        if let Some(cell) = self.any(rng, |_| true).map(|part| part.cell) {
            self.drop(cell);
        }
    }

    /// A piece of a way gets faster or slower belts.
    fn change_speed(&mut self, rng: &mut Rng) {
        let Some(start) = self.any(rng, |part| part.kind.is_belt()).cloned() else { return };
        let belts = self.belts();
        if belts.is_empty() {
            return;
        }
        let kind = belts[rng.below(belts.len() as u32) as usize];
        let mut cell = start.cell;
        for _ in 0..1 + rng.below(12) {
            let Some(part) = self.parts.get_mut(&cell).filter(|part| part.kind.is_belt()) else {
                break;
            };
            part.kind = kind;
            cell = cell.step(part.dir);
        }
    }

    fn turn(&mut self, rng: &mut Rng) {
        let Some(mut part) = self.any(rng, |part| !part.kind.is_station()).cloned() else { return };
        match rng.below(3) {
            0 if !part.kind.is_belt() => part.mirror = !part.mirror,
            _ => part.dir = DIRS[rng.below(4) as usize],
        }
        self.drop(part.cell);
        self.put(part);
    }

    /// A machine moves by a field, or everything beyond a line does.
    fn shift(&mut self, rng: &mut Rng) {
        let dir = DIRS[rng.below(4) as usize];
        if rng.percent(60) {
            let is_machine = |part: &PartSpec| !part.kind.is_belt() && !part.kind.is_station();
            let Some(mut part) = self.any(rng, is_machine).cloned() else { return };
            self.drop(part.cell);
            part.cell = part.cell.step(dir);
            self.put(part);
            return;
        }
        let corner = self.free_cell(rng);
        let other = self.free_cell(rng);
        let inside = |cell: Cell| {
            (corner.x.min(other.x)..=corner.x.max(other.x)).contains(&cell.x)
                && (corner.y.min(other.y)..=corner.y.max(other.y)).contains(&cell.y)
        };
        let is_moved = |part: &&PartSpec| inside(part.cell) && !part.kind.is_station();
        let moved: Vec<PartSpec> = self.parts.values().filter(is_moved).cloned().collect();
        moved.iter().for_each(|part| self.drop(part.cell));
        for mut part in moved {
            part.cell = part.cell.step(dir);
            self.put(part);
        }
    }

    fn move_a_station(&mut self, rng: &mut Rng) {
        let Some(old) = self.any(rng, |part| part.kind == PartKind::CartStart).cloned() else {
            return;
        };
        let Some(end) = old.partner() else { return };
        let near = |cell: Cell, rng: &mut Rng| {
            Cell::new(cell.x + rng.below(3) as i16 - 1, cell.y + rng.below(3) as i16 - 1)
        };
        let stations = planner::cart(near(old.cell, rng), near(end, rng), rng.below(4) as usize);
        let fits = |spec: &PartSpec| spec.cells().all(|cell| self.world().layout.is_usable(cell));
        if stations.iter().all(fits) {
            self.drop(old.cell);
            stations.into_iter().for_each(|spec| self.put(spec));
        }
    }

    fn put_a_machine(&mut self, rng: &mut Rng) {
        let known = &self.table.content().airport.parts;
        let kinds: Vec<PartKind> =
            known.iter().copied().filter(|kind| !kind.is_belt() && !kind.is_station()).collect();
        if kinds.is_empty() {
            return;
        }
        let kind = kinds[rng.below(kinds.len() as u32) as usize];
        let on_a_belt = self.any(rng, |part| part.kind.is_belt()).map(|part| (part.cell, part.dir));
        let (cell, dir) = on_a_belt
            .filter(|_| rng.percent(85))
            .unwrap_or_else(|| (self.free_cell(rng), DIRS[rng.below(4) as usize]));
        let mut spec = PartSpec::new(kind, cell, dir).mirrored(rng.percent(50));
        self.configure(&mut spec, rng);
        self.put(spec);
    }

    fn set(&mut self, rng: &mut Rng) {
        let Some(mut part) = self.any(rng, |part| part.kind != PartKind::Reader).cloned() else {
            return;
        };
        self.configure(&mut part, rng);
        self.parts.insert(part.cell, part);
    }

    fn configure(&self, part: &mut PartSpec, rng: &mut Rng) {
        if part.kind.has_rule() {
            part.config = Config::Rule(self.rule(rng));
        } else if part.kind.is_store() {
            part.config = Config::Lead(LEADS[rng.below(LEADS.len() as u32) as usize]);
        } else if part.accepts(&Config::First(None)) {
            let sides =
                [None, Some(Side::Back), Some(Side::Left), Some(Side::Right), Some(Side::Front)];
            part.config = match sides[rng.below(5) as usize] {
                None => Config::None,
                side => Config::First(side),
            };
        }
    }

    fn rule(&self, rng: &mut Rng) -> Rule {
        let airport = &self.table.content().airport;
        let flights = airport.flights.len() as u32;
        let condition = match rng.below(10) {
            0 => {
                let kinds: Vec<BagKind> =
                    airport.flights.iter().flat_map(|flight| flight.mix.keys().copied()).collect();
                Condition::Kind { kind: kinds[rng.below(kinds.len() as u32) as usize] }
            }
            1 => {
                let of = [
                    Status::Early,
                    Status::Cleared,
                    Status::Suspicious,
                    Status::Unscreened,
                    Status::Unread,
                ];
                Condition::Status { status: of[rng.below(of.len() as u32) as usize] }
            }
            2 if airport.flights.iter().any(|flight| flight.priority > 0) => {
                Condition::Class { class: TravelClass::Priority }
            }
            3 => Condition::TimeLeft { seconds: 5 * (1 + rng.below(8)) },
            _ => {
                let mut of: Vec<u8> = (0..flights as u8).collect();
                rng.shuffle(&mut of);
                of.truncate(1 + rng.below(flights.div_ceil(2)) as usize);
                of.sort_unstable();
                Condition::Flight { flights: of }
            }
        };
        Rule { condition, except: rng.percent(25), full: false }
    }
}
