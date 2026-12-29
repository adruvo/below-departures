//! Plays an airport by its calendar, with the orders a player has: every letter gets an answer, a stamp is
//! spent, a machine is built, and after a bad day the same timetable comes again.

use std::collections::BTreeSet;
use std::sync::Arc;

use sim::Command;
use sim::content::Content;
use sim::report::Report;
use sim::upstairs::Stall;
use sim::world::World;

use crate::bot::{self, Mind};
use crate::clumsy::watches_the_fuse;

/// One day of such a career.
#[derive(Clone, Debug)]
pub struct Day {
    /// The card of the evening before, `None` when it was quiet or all were played.
    pub card: Option<String>,
    pub coming: Vec<String>,
    pub left: Vec<String>,
    pub report: Report,
    pub money: u32,
    /// What stood in front of the desks.
    pub upstairs: Vec<Stall>,
    /// How much of the fuse was used at the busiest moment, in percent, and how often it blew. 0 where power does not matter.
    pub power: (u32, u32),
    /// Hold bars that watch the fuse.
    pub bars: usize,
}

#[derive(Clone, Debug)]
pub struct Career {
    pub world: World,
    pub days: Vec<Day>,
    /// Contracts that were on target once.
    pub fulfilled: BTreeSet<String>,
    pub is_won: bool,
}

/// Plays until the goal is reached after the last card or `most` days are over. `choice` says which of the
/// two at a crossroads gets the slot, 0 or 1.
pub fn play(airport: Arc<Content>, seed: u64, choice: usize, mind: Mind, most: usize) -> Career {
    play_from(World::career(airport, seed), choice, mind, most)
}

/// The same from an evening somebody else has brought about.
pub fn play_from(world: World, choice: usize, mind: Mind, most: usize) -> Career {
    play_with(world, choice, mind, most, |_| {})
}

/// The same, and every night `touch` has the last word before the airport opens.
pub fn play_with(
    world: World,
    choice: usize,
    mind: Mind,
    most: usize,
    touch: impl Fn(&mut World),
) -> Career {
    play_as(world, choice, most, |world| {
        bot::settle_in(world, mind);
        touch(world);
    })
}

/// The same with somebody else at the board: `settle_in` is a whole night, after the letters.
pub fn play_as(
    mut world: World,
    choice: usize,
    most: usize,
    mut settle_in: impl FnMut(&mut World),
) -> Career {
    let mut days = Vec::new();
    let mut fulfilled = BTreeSet::new();
    while days.len() < most && !world.books.finished {
        // Whoever has nothing left asks the town, as anybody would.
        if world.check(&Command::AskForHelp).is_ok() {
            let helped = world.apply(Command::AskForHelp);
            debug_assert_eq!(helped, Ok(()));
        }
        let coming = sign_all(&mut world, choice);
        let diary = world.books.diary.clone().unwrap_or_default();
        let card = diary.tonight.map(|played| played.card).filter(|card| !card.is_empty());
        settle_in(&mut world);
        let upstairs = world.books.upstairs.clone();
        let limit = world.power_limit();
        let bars = world.layout.iter().filter(|(_, part)| watches_the_fuse(&part.spec)).count();
        bot::run_day(&mut world);
        let fuse = world.fuse;
        let power = limit.map_or((0, 0), |limit| (fuse.peak * 100 / limit.max(1), fuse.blown));
        let Some(report) = world.report().cloned() else { break };
        let met = report.contracts.iter().filter(|contract| contract.met);
        fulfilled.extend(met.map(|contract| contract.contract.clone()));
        days.push(Day {
            card,
            coming,
            left: diary.left,
            report,
            money: world.books.money,
            upstairs,
            power,
            bars,
        });
    }
    let is_won = world.books.finished;
    Career { world, days, fulfilled, is_won }
}

/// Says yes to everybody who asks tonight.
pub fn sign_all(world: &mut World, choice: usize) -> Vec<String> {
    let offers = world.books.offers.clone();
    for contract in offers.iter().cloned() {
        let person = world.people_for(&contract).get(choice).map(|person| person.id.clone());
        let order = match person {
            Some(person) => Command::SignFor { contract, person },
            None => Command::SignContract { contract },
        };
        let signed = world.apply(order);
        debug_assert_eq!(signed, Ok(()));
    }
    offers
}
