//! An average player who is no engineer: one good idea an evening and not always the best one, a wish
//! forgotten now and then, a repair that comes a day late. The careers of this bot say how long an
//! airport lasts, those of [`crate::calendar::play`] only that it can be won.

use std::cmp::Reverse;
use std::sync::Arc;

use sim::content::Content;
use sim::part::PartSpec;
use sim::rng::Rng;
use sim::world::World;

use crate::bot::{self, Mind};
use crate::calendar::{self, Career};
use crate::drafts;

/// The number of these players among the streams of chance.
const STREAM: u64 = 77;
/// So many percent of the first tries are as good as it gets, miss one contract, miss two. The rest miss
/// three.
const FIRST_TRY: [u32; 3] = [50, 35, 10];
/// Percent of the bags of the best plan. A hall that is one great jam nobody opens the doors with.
const PASSABLE: u32 = 90;

/// Somebody who plays like that. The same seed makes the same mistakes.
#[derive(Clone, Debug)]
pub struct Clumsy {
    rng: Rng,
    /// Who flew the last time, and how often in a row.
    known: Vec<String>,
    tries: usize,
}

impl Clumsy {
    pub fn new(seed: u64) -> Self {
        Self { rng: Rng::stream(seed, &[STREAM]), known: Vec::new(), tries: 0 }
    }

    /// The whole night of such a player, after the letters.
    pub fn settle_in(&mut self, world: &mut World) {
        let mut flying: Vec<String> =
            world.books.signed.iter().map(|signed| signed.contract.clone()).collect();
        flying.sort_unstable();
        self.tries = if flying == self.known { self.tries + 1 } else { 0 };
        self.known = flying;
        let slips = self.slips().saturating_sub(self.tries);
        bot::spend_stamps(world);
        // Land that nobody needs tomorrow waits until there is money for it.
        bot::reach_ground(world);
        let Some(place) = plan_with(world, slips) else { return };
        let built = world.apply(bot::rebuild(world, place));
        debug_assert_eq!(built, Ok(()));
    }

    /// So many contracts are missed tomorrow that a better plan would keep.
    fn slips(&mut self) -> usize {
        let roll = self.rng.below(100);
        let mut most = 0;
        for (slips, chance) in FIRST_TRY.into_iter().enumerate() {
            most += chance;
            if roll < most {
                return slips;
            }
        }
        FIRST_TRY.len()
    }
}

/// A plan with which so many contracts are missed that others keep, or the nearest there is.
fn plan_with(world: &World, slips: usize) -> Option<Vec<PartSpec>> {
    let mut plans: Vec<(usize, u32, Vec<PartSpec>)> = Vec::new();
    for (_, place) in drafts::all(world, Mind::Open) {
        let mut trial = world.clone();
        if trial.apply(bot::rebuild(&trial, place.clone())).is_err() {
            continue;
        }
        bot::run_day(&mut trial);
        let Some(report) = trial.report() else { continue };
        let met = report.contracts.iter().filter(|contract| contract.met).count();
        plans.push((met, report.delivered, place));
    }
    let best = plans.iter().map(|(met, ..)| *met).max()?;
    let most = plans.iter().map(|(_, delivered, _)| *delivered).max()?;
    plans.retain(|(_, delivered, _)| delivered * 100 >= most * PASSABLE);
    // Nobody misses everything.
    let wanted = best.saturating_sub(slips).max(1);
    let nearest = |(met, delivered, _): &(usize, u32, Vec<PartSpec>)| {
        (met.abs_diff(wanted), Reverse(*delivered))
    };
    plans.into_iter().min_by_key(nearest).map(|(.., place)| place)
}

/// Plays until the goal is reached or `most` days are over.
pub fn play(airport: Arc<Content>, seed: u64, choice: usize, most: usize) -> Career {
    let mut player = Clumsy::new(seed);
    calendar::play_as(World::career(airport, seed), choice, most, |world| player.settle_in(world))
}
