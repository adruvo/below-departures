//! The schedule of the day: the same empty hall, the same flights and the same money for everybody
//! in the world, made from the date. Whoever has the most in the till in the evening is ahead.

use std::sync::Arc;

use crate::command::Command;
use crate::content::{Content, ContractDef};
use crate::replay::Replay;
use crate::rng::Rng;
use crate::share::{MOST_PARTS, is_near, is_sane_part, pack, unpack};
use crate::world::{Time, World};

/// Contracts on the board of one day.
const FEWEST: usize = 6;
const MORE: u32 = 4;
/// Money to start with: this much, and more for each bag.
const PURSE: u32 = 14_000;
const PER_BAG: u32 = 14;
/// Airlines pay so many times as much on this day, and fine so many times as much. A machine costs more
/// than one usual day brings: without this an empty hall would have the most in the till.
const GENEROUS: u32 = 10;
/// Days on which something goes wrong, in percent.
const TROUBLED: u32 = 40;

/// The airport of a day, out of those in `ids`. The same everywhere.
pub fn airport_of(date: u32, ids: &[String]) -> Option<&String> {
    // Neighbouring days show different places, and every place comes once in a round.
    let round = date / ids.len().max(1) as u32;
    let mut order: Vec<&String> = ids.iter().collect();
    Rng::stream(u64::from(round), &[8]).shuffle(&mut order);
    order.get(date as usize % ids.len().max(1)).copied()
}

/// Rewrites an airport for one day. `date` counts days, from any day on.
pub fn schedule(content: &Content, date: u32) -> Content {
    let mut content = content.clone();
    let mut rng = Rng::stream(u64::from(date), &[9]);
    let airport = &mut content.airport;
    airport.date = Some(date);
    let mut open: Vec<ContractDef> =
        airport.contracts.drain(..).filter(|contract| contract.needs.is_none()).collect();
    rng.shuffle(&mut open);
    open.truncate(FEWEST + rng.below(MORE) as usize);
    open.sort_by_key(|contract| (contract.day, contract.id.clone()));
    let flies = |code: &String| open.iter().any(|contract| contract.flights.contains(code));
    let planned: u32 =
        airport.flights.iter().filter(|def| flies(&def.code)).map(|def| def.all_bags()).sum();
    airport.money = (PURSE + PER_BAG * planned).next_multiple_of(500);
    airport.signed = open.iter().map(|contract| contract.id.clone()).collect();
    airport.goal = open.len() as u32;
    for contract in &mut open {
        contract.reward *= GENEROUS;
    }
    airport.fee *= GENEROUS;
    airport.contracts = open;
    // One day is too short to buy land.
    for parcel in &mut airport.parcels {
        parcel.cost = 0;
    }
    airport.parts.extend(std::mem::take(&mut airport.unlocks).into_iter().flatten());
    airport.parts.sort_unstable();
    airport.parts.dedup();
    airport.built.clear();
    airport.troubles = airport.troubles.take().filter(|_| rng.percent(TROUBLED));
    if let Some(troubles) = &mut airport.troubles {
        (troubles.from_day, troubles.every) = (1, 1);
        rng.shuffle(&mut troubles.kinds);
    }
    content
}

/// No plan of a player comes near this many orders.
const MOST_ORDERS: usize = 20_000;

/// What was in the till in the evening of this day, for somebody who played it like this. `None`
/// when nobody can have played it like this. The plan comes from a stranger.
pub fn judge(content: &Content, date: u32, plan: &[u8]) -> Option<u32> {
    let replay: Replay = unpack(plan)?;
    let orders = &replay.commands;
    let is_ours = replay.seed == u64::from(date) && replay.airport == content.airport.id;
    if !is_ours || orders.len() > MOST_ORDERS || !orders.iter().all(|one| is_sane(&one.command)) {
        return None;
    }
    let is_open = |world: &World| world.books.day == 1;
    let mut world = World::daily(content, date);
    for logged in orders {
        world.run_until(logged.clock);
        // Nothing can be ordered after the evening.
        if !is_open(&world) || world.clock != logged.clock {
            return None;
        }
        world.apply(logged.command.clone()).ok()?;
    }
    world.run_until(u32::MAX);
    (world.time == Time::Night && !is_open(&world)).then_some(world.books.money)
}

/// Before anything is reckoned with its numbers.
fn is_sane(command: &Command) -> bool {
    match command {
        Command::Edit { remove, place } => {
            remove.len() + place.len() <= 2 * MOST_PARTS
                && remove.iter().copied().all(is_near)
                && place.iter().all(is_sane_part)
        }
        Command::Configure { cell, .. } => is_near(*cell),
        _ => true,
    }
}

impl World {
    /// How the day was played, for others to look at. See [`judge`].
    pub fn plan_of_day(&self) -> Vec<u8> {
        pack(&self.replay())
    }

    pub fn daily(content: &Content, date: u32) -> Self {
        Self::new(Arc::new(schedule(content, date)), u64::from(date))
    }
}
