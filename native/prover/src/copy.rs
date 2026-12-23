//! Somebody carries the machine of one airport to the next and builds it there as it was. Not
//! carelessly: its gates are laid on the gates there, its rules name them, and every hall gets a
//! belt to where the old machine took its bags.

use std::collections::{BTreeMap, BTreeSet, VecDeque};

use sim::grid::{Cell, Dir};
use sim::layout::Layout;
use sim::part::{Config, PartKind, PartSpec};
use sim::planner;
use sim::report::Report;
use sim::rule::{Condition, Rule};
use sim::world::World;
use sim::{Command, CommandError};

use crate::bot;

/// How far a copy lies from where its machine stood.
type Shift = i16;

/// The machine of `old` at `new` in every place where at least one of its gates meets a gate.
pub fn moved(old: &World, new: &World) -> Vec<Vec<PartSpec>> {
    let columns = |world: &World| -> Vec<i16> {
        world.content.airport.stands.iter().map(|stand| stand.cell.x).collect()
    };
    let (from, to) = (columns(old), columns(new));
    let shifts: BTreeSet<Shift> =
        to.iter().flat_map(|x| from.iter().map(move |old| x - old)).collect();
    let mut empty = new.clone();
    empty.apply(bot::rebuild(new, Vec::new())).expect("a floor can be cleared");
    shifts.into_iter().map(|shift| moved_by(old, &empty, shift)).collect()
}

fn moved_by(old: &World, new: &World, shift: Shift) -> Vec<PartSpec> {
    let parts = old.layout.iter().map(|(_, part)| &part.spec);
    let parts: Vec<PartSpec> = parts.filter(|spec| !spec.kind.is_fixed()).cloned().collect();
    let corner = Cell::new(0, 0);
    let there = planner::moved(&parts, corner, Cell::new(shift, 0), 0);
    let mut place = what_fits(new, there);
    join_halls(old, new, shift, &mut place);
    place.into_iter().map(|spec| by_gate(old, new, shift, spec)).collect()
}

/// What stands on ground that is not there is left out, and everything else is kept.
fn what_fits(new: &World, parts: Vec<PartSpec>) -> Vec<PartSpec> {
    let fits = |spec: &PartSpec| {
        if spec.kind.is_station() {
            let is_ground = |cell| {
                new.layout.is_usable(cell)
                    && !new.layout.is_tunnel(cell)
                    && new.layout.at(cell).is_none()
            };
            return spec.cells().all(|cell| is_ground(cell) && !new.layout.is_low(cell));
        }
        let alone = Command::Edit { remove: Vec::new(), place: vec![spec.clone()] };
        new.check(&alone).is_ok()
    };
    let kept: Vec<PartSpec> = parts.into_iter().filter(fits).collect();
    // A cart needs both of its stations.
    let stands = |cell| kept.iter().any(|spec| spec.cell == cell);
    kept.iter().filter(|spec| spec.partner().is_none_or(stands)).cloned().collect()
}

/// Leads every hall that the copy does not touch to it: to where the old hall of its number handed
/// over its bags, and if that is not there, to the next belt of the machine.
fn join_halls(old: &World, new: &World, shift: Shift, place: &mut Vec<PartSpec>) {
    let entries: Vec<Cell> = old
        .content
        .airport
        .sources
        .iter()
        .map(|hall| hall.cell.step(hall.dir))
        .map(|cell| Cell::new(cell.x + shift, cell.y))
        .collect();
    let machine = place.clone();
    for (index, hall) in new.content.airport.sources.iter().enumerate() {
        let start = hall.cell.step(hall.dir);
        if place.iter().any(|spec| spec.cells().any(|cell| cell == start)) {
            continue;
        }
        let entry = entries[index % entries.len()];
        let mut ground = Ground::new(&new.layout, place);
        let is_entry = |spec: &&PartSpec| spec.cell == entry && takes_bags(spec);
        let goal = machine.iter().find(is_entry);
        let whole: Vec<&PartSpec> = machine.iter().filter(|spec| takes_bags(spec)).collect();
        let Some((mut way, from)) = ground.lead_in(start, hall.dir) else { continue };
        let goals = [goal.into_iter().collect(), whole];
        let belts = goals.iter().find_map(|goals| ground.way(from, hall.dir, goals));
        if let Some(belts) = belts {
            way.extend(belts);
            place.extend(way);
        }
    }
}

fn takes_bags(spec: &PartSpec) -> bool {
    use PartKind::{Belt, ExpressBelt, FastBelt, Reader, SorterTrack};
    matches!(spec.kind, Belt | FastBelt | ExpressBelt | Reader | SorterTrack)
}

/// The floor with what stands on it already.
struct Ground<'a> {
    layout: &'a Layout,
    taken: BTreeSet<Cell>,
}

impl<'a> Ground<'a> {
    fn new(layout: &'a Layout, place: &[PartSpec]) -> Self {
        Self { layout, taken: place.iter().flat_map(PartSpec::cells).collect() }
    }

    fn is_free(&self, cell: Cell) -> bool {
        let is_ground = self.layout.is_usable(cell) && !self.layout.is_tunnel(cell);
        is_ground && self.layout.at(cell).is_none() && !self.taken.contains(&cell)
    }

    /// A reader below the hall, and a lift for the ones upstairs. With the cell behind them.
    fn lead_in(&mut self, start: Cell, dir: Dir) -> Option<(Vec<PartSpec>, Cell)> {
        let mut way = vec![PartSpec::new(PartKind::Reader, start, dir)];
        let mut next = start.step(dir);
        if start.is_upstairs() {
            let has_room = |cell: &Cell| {
                let below = cell.downstairs();
                self.is_free(*cell) && self.is_free(below) && self.is_free(below.step(dir))
            };
            while !has_room(&next) {
                if !self.is_free(next) {
                    return None;
                }
                way.push(PartSpec::new(PartKind::ExpressBelt, next, dir));
                next = next.step(dir);
            }
            way.push(PartSpec::new(PartKind::Lift, next, dir));
            next = next.downstairs().step(dir);
        }
        let is_free = self.is_free(start) && self.is_free(next);
        self.taken.extend(way.iter().flat_map(PartSpec::cells));
        is_free.then_some((way, next))
    }

    /// The shortest way for a belt from `start` into the side or the end of one of `goals`.
    fn way(&self, start: Cell, dir: Dir, goals: &[&PartSpec]) -> Option<Vec<PartSpec>> {
        let goals: BTreeMap<Cell, Dir> = goals.iter().map(|spec| (spec.cell, spec.dir)).collect();
        let mut came: BTreeMap<Cell, Dir> = BTreeMap::from([(start, dir)]);
        let mut open = VecDeque::from([start]);
        while let Some(cell) = open.pop_front() {
            for dir in Dir::ALL {
                let next = cell.step(dir);
                if goals.get(&next).is_some_and(|goal| dir != goal.back()) {
                    return Some(belts(&came, start, cell, dir));
                }
                if self.is_free(next) && !came.contains_key(&next) {
                    came.insert(next, dir);
                    open.push_back(next);
                }
            }
        }
        None
    }
}

/// The belts of a way that ends in `last` and leaves it towards `dir`.
fn belts(came: &BTreeMap<Cell, Dir>, start: Cell, last: Cell, dir: Dir) -> Vec<PartSpec> {
    let (mut cell, mut dir) = (last, dir);
    let mut way = vec![PartSpec::new(PartKind::ExpressBelt, cell, dir)];
    while cell != start {
        dir = came[&cell];
        cell = cell.step(dir.back());
        way.push(PartSpec::new(PartKind::ExpressBelt, cell, dir));
    }
    way
}

/// Rules for a flight become rules for the gate it left from, and gates the ones they lie on now.
fn by_gate(old: &World, new: &World, shift: Shift, spec: PartSpec) -> PartSpec {
    let Config::Rule(rule) = &spec.config else { return spec };
    let gates: Vec<u8> = match &rule.condition {
        Condition::Flight { flights } => {
            flights.iter().map(|flight| old.flights.get(*flight).stand).collect()
        }
        Condition::Gate { gates } => gates.clone(),
        _ => return spec,
    };
    let lies_on = |gate: &u8| {
        let column = old.content.airport.stands[usize::from(*gate)].cell.x + shift;
        let mut stands = new.content.airport.stands.iter();
        stands.position(|stand| stand.cell.x == column).map(|index| index as u8)
    };
    let gates = gates.iter().filter_map(lies_on).collect();
    let rule = Rule { except: rule.except, ..Rule::gates(gates) };
    PartSpec { config: Config::Rule(rule), ..spec }
}

/// The day tomorrow with this machine instead of what stands there.
pub fn day_with(world: &World, place: Vec<PartSpec>) -> Result<Report, CommandError> {
    let mut world = world.clone();
    world.apply(bot::rebuild(&world, place))?;
    bot::run_day(&mut world);
    Ok(world.report().expect("the day is over").clone())
}
