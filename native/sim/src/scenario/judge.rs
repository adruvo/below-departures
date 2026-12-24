//! Whether somebody can have played it like that. The plan comes from a stranger, so it may be wrong, and
//! it may be made to keep us busy.

use crate::command::Command;
use crate::content::Content;
use crate::history::Direction;
use crate::replay::Replay;
use crate::share::{MOST_PARTS, is_near, is_sane_part, unpack};
use crate::world::{Time, World};

/// No plan of a player comes near this many orders.
const MOST_ORDERS: usize = 20_000;
/// The parts that all orders together may take up and lay down. A day of three thousand changes in a
/// hall of two thousand parts needs less than half of it, and it is worked off in two seconds.
const MOST_WORK: usize = 2_000_000;
/// Whatever is changed, the belts are put in order again. For so many parts that is as much work as
/// laying one.
const PARTS_LOOKED_AT: usize = 8;

/// The scores of somebody who played it like this, or `None` when nobody can have done that.
pub fn judge(content: &Content, scenario: &str, deal: u64, plan: &[u8]) -> Option<Vec<u32>> {
    let replay: Replay = unpack(plan)?;
    let orders = &replay.commands;
    // Another version of the game would play another day.
    let is_ours = replay.edition == content.edition()
        && replay.seed == deal
        && replay.airport == content.airport.id;
    if !is_ours || orders.len() > MOST_ORDERS || !orders.iter().all(|one| is_sane(&one.command)) {
        return None;
    }
    let mut world = World::played(content, scenario, deal)?;
    let mut work = 0;
    for logged in orders {
        world.run_until(logged.clock);
        work += world.work_of(&logged.command);
        if world.clock != logged.clock || work > MOST_WORK {
            return None;
        }
        world.apply(logged.command.clone()).ok()?;
    }
    world.run_until(u32::MAX);
    (world.time == Time::Night && world.is_played_out()).then(|| world.scores()).flatten()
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
    fn work_of(&self, command: &Command) -> usize {
        let parts = |command: &Command| match command {
            Command::Edit { remove, place } => remove.len() + place.len(),
            _ => 0,
        };
        let touched = match command {
            Command::Undo => self.history.peek(Direction::Undo).map_or(0, parts),
            Command::Redo => self.history.peek(Direction::Redo).map_or(0, parts),
            _ => parts(command),
        };
        touched + self.layout.part_count() / PARTS_LOOKED_AT
    }
}
