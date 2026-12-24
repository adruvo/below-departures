//! A player who takes the page at its word: does what the repair of a cause says, at the place it
//! names, and nothing else.

use std::collections::BTreeSet;

use sim::Command;
use sim::cause::{Cause, Verdict};
use sim::grid::{Cell, Dir, UPSTAIRS};
use sim::part::{Config, PartKind, PartSpec};
use sim::rule::{Condition, Rule};
use sim::world::World;

/// Does what is said about `why`. `was` is the machine before the mistake, the player remembers what
/// stood beside the place. False when the words leave open what to do exactly.
pub fn mend(world: &mut World, was: &World, why: &Verdict) -> bool {
    world.books.money = 1_000_000;
    match why.cause {
        Cause::GateCut if why.other.is_some() => {
            let stand = why.other.expect("it was asked");
            let moves =
                why.flights.iter().map(|flight| Command::MoveFlight { flight: *flight, stand });
            moves.fold(false, |is_done, order| world.apply(order).is_ok() || is_done)
        }
        Cause::HallCut
        | Cause::GateCut
        | Cause::DeadEnd
        | Cause::NoSideBelt
        | Cause::OpenRing
        | Cause::TurnedAway
        | Cause::NoCrossing => {
            let gap = gap_at(world, was, why.place);
            put_back(world, was, |spec| spec.cells().any(|cell| gap.contains(&cell)))
        }
        Cause::NotRead => put_back(world, was, |spec| spec.kind == PartKind::Reader),
        Cause::NotScreened => put_back(world, was, |spec| {
            matches!(spec.kind, PartKind::Scanner | PartKind::BigScanner)
        }),
        Cause::NoSecondLook => put_back(world, was, |spec| spec.kind == PartKind::SecondLook),
        Cause::WrongWay => {
            let Some(sign) = sign_at(world, why.place) else { return false };
            let place = vec![PartSpec { mirror: !sign.mirror, ..sign }];
            world.apply(Command::Edit { remove: Vec::new(), place }).is_ok()
        }
        Cause::NoRule | Cause::NoExit | Cause::SentAway => {
            let is_done =
                let_out(world, why, why.place, &why.flights, why.cause != Cause::SentAway);
            let mut also = why.also.iter();
            is_done && also.all(|(flight, cell)| let_out(world, why, *cell, &[*flight], true))
        }
        _ => false,
    }
}

fn sign_at(world: &World, cell: Cell) -> Option<PartSpec> {
    world.layout.part_at(cell).map(|part| part.spec.clone()).filter(|spec| spec.kind.has_rule())
}

/// Puts flights on the list of the sign, or takes them off. A sign for gates gets the gate it says.
fn let_out(world: &mut World, why: &Verdict, at: Cell, flights: &[u8], goes_out: bool) -> bool {
    let Some(sign) = sign_at(world, at) else { return false };
    let mut rule = sign.rule().cloned().unwrap_or_default();
    if matches!(rule.condition, Condition::None) {
        rule = Rule { condition: Condition::Flight { flights: Vec::new() }, except: false };
    }
    if rule.except && !goes_out {
        rule.except = false;
        return world.apply(Command::Configure { cell: at, config: Config::Rule(rule) }).is_ok();
    }
    let stand = |id: &u8| why.gate.unwrap_or(world.flights.get(*id).stand);
    let (list, named) = match &mut rule.condition {
        Condition::Flight { flights: list } => (list, flights.to_vec()),
        Condition::Gate { gates } => (gates, flights.iter().map(stand).collect()),
        _ => return false,
    };
    list.retain(|id| !named.contains(id));
    if goes_out != rule.except {
        list.extend(named);
        list.sort_unstable();
        list.dedup();
    }
    world.apply(Command::Configure { cell: at, config: Config::Rule(rule) }).is_ok()
}

/// All fields from a place on where something else stood before: a belt is laid all the way.
fn gap_at(world: &World, was: &World, place: Cell) -> BTreeSet<Cell> {
    let spec = |world: &World, cell: Cell| world.layout.part_at(cell).map(|part| part.spec.clone());
    let mut gap = BTreeSet::from([place]);
    let mut open = vec![place];
    while let Some(cell) = open.pop() {
        // A lift goes on above or below.
        let floors = [Cell::new(cell.x, cell.y - UPSTAIRS), Cell::new(cell.x, cell.y + UPSTAIRS)];
        for next in Dir::ALL.map(|dir| cell.step(dir)).into_iter().chain(floors) {
            if spec(was, next).is_some() && spec(was, next) != spec(world, next) && gap.insert(next)
            {
                open.push(next);
            }
        }
    }
    gap
}

/// Sets the parts as they were, with their rules.
fn put_back(world: &mut World, was: &World, is_meant: impl Fn(&PartSpec) -> bool) -> bool {
    let ids = was.layout.sorted_ids();
    let specs = ids.into_iter().map(|id| was.layout.part(id).spec.clone());
    let is_gone =
        |spec: &PartSpec| world.layout.part_at(spec.cell).map(|part| &part.spec) != Some(spec);
    let place: Vec<PartSpec> =
        specs.filter(|spec| !spec.kind.is_fixed() && is_meant(spec) && is_gone(spec)).collect();
    !place.is_empty() && world.apply(Command::Edit { remove: Vec::new(), place }).is_ok()
}
