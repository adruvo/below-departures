//! An average player who is no engineer: one good idea an evening and not always the best one, a wish
//! forgotten now and then, a repair that comes a day late. What went worst gets mended first. The careers of this bot say how long an
//! airport lasts, those of [`crate::calendar::play`] only that it can be won.

use std::cmp::Reverse;
use std::sync::Arc;

use sim::arrival::Setting;
use sim::content::Content;
use sim::hold::Until;
use sim::part::{Config, PartSpec};
use sim::rng::Rng;
use sim::world::World;

use crate::bot::{self, Mind};
use crate::calendar::{self, Career};
use crate::drafts;
use crate::hall;
use crate::wished::Evening;

/// The number of these players among the streams of chance.
const STREAM: u64 = 77;
/// Percent of the bags of the best plan. A hall that is one great jam nobody opens the doors with.
const PASSABLE: u32 = 90;
/// Percent of all bags that have to fly. Nobody gives a whole evening away for one wish.
const SOBER: u32 = 75;
/// Not everybody has the same hand. Careful, like most, in a hurry.
const HANDS: [Hand; 3] = [
    Hand { first_try: [65, 30, 5] },
    Hand { first_try: [50, 35, 10] },
    Hand { first_try: [35, 35, 20] },
];

#[derive(Clone, Copy, Debug)]
struct Hand {
    /// So many percent of the first tries are as good as it gets, miss one contract, miss two. The rest miss three.
    first_try: [u32; 3],
}

/// Somebody who plays like that. The same seed makes the same mistakes.
#[derive(Clone, Debug)]
pub struct Clumsy {
    rng: Rng,
    hand: Hand,
    /// Who flew the last time, and how often in a row.
    known: Vec<String>,
    tries: usize,
}

impl Clumsy {
    pub fn new(seed: u64) -> Self {
        let hand = HANDS[seed as usize % HANDS.len()];
        Self { rng: Rng::stream(seed, &[STREAM]), hand, known: Vec::new(), tries: 0 }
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
        // With water on the floor everybody looks for a dry place.
        if !world.content.airport.damp.is_empty() {
            bot::buy_all_land(world);
        }
        let sore = sore_point(world);
        // What the letter warns of is heard on a good evening. After a bad one the report has said what to mend.
        let heard = sore.clone().or_else(|| warned_of(world).filter(|_| slips == 0));
        let place = heard
            .and_then(|contract| with_wish(world, &contract))
            .filter(|place| is_sober(world, place))
            .or_else(|| Self::plan_with(world, slips, sore.as_deref()));
        if let Some(place) = place {
            let built = world.apply(bot::rebuild(world, place));
            debug_assert_eq!(built, Ok(()));
        }
        // After a bad day somebody goes upstairs and looks at the desks.
        if sore.is_some() {
            hall::furnish(world);
        }
    }

    /// So many contracts are missed tomorrow that a better plan would keep.
    fn slips(&mut self) -> usize {
        let roll = self.rng.below(100);
        let mut most = 0;
        for (slips, chance) in self.hand.first_try.into_iter().enumerate() {
            most += chance;
            if roll < most {
                return slips;
            }
        }
        self.hand.first_try.len()
    }

    /// A plan with which so many contracts are missed that others keep, or the nearest there is. One that
    /// mends `sore` goes before all others.
    fn plan_with(world: &World, slips: usize, sore: Option<&str>) -> Option<Vec<PartSpec>> {
        let mut drafts: Vec<Draft> = Vec::new();
        // After a dark evening the report names the bar that watches the fuse.
        let is_warned = world.fuse.blown > 0 && world.knows(Setting::WatchFuse);
        for (_, place) in drafts::all(world, Mind::Open) {
            let mut trial = world.clone();
            if trial.apply(bot::rebuild(&trial, place.clone())).is_err() {
                continue;
            }
            bot::run_day(&mut trial);
            let Some(report) = trial.report() else { continue };
            let missed = report.contracts.iter().filter(|contract| !contract.met);
            let is_sore = missed.clone().any(|contract| Some(contract.contract.as_str()) == sore);
            let met = report.contracts.len() - missed.count();
            let is_blind = is_warned && !place.iter().any(watches_the_fuse);
            drafts.push(Draft { place, met, delivered: report.delivered, is_sore, is_blind });
        }
        let best = drafts.iter().map(|draft| draft.met).max()?;
        let most = drafts.iter().map(|draft| draft.delivered).max()?;
        drafts.retain(|draft| draft.delivered * 100 >= most * PASSABLE);
        // Nobody misses everything.
        let wanted = best.saturating_sub(slips).max(1);
        let nearest = |draft: &Draft| {
            (draft.is_blind, draft.is_sore, draft.met.abs_diff(wanted), Reverse(draft.delivered))
        };
        drafts.into_iter().min_by_key(nearest).map(|draft| draft.place)
    }
}

/// The contract that went worst yesterday. The report says why, and that is what gets mended first.
fn sore_point(world: &World) -> Option<String> {
    let missed = world.report()?.contracts.iter().filter(|contract| !contract.met);
    missed.min_by_key(|contract| contract.percent).map(|contract| contract.contract.clone())
}

/// The contract whose animals have too few warm places, as the board says it at night.
fn warned_of(world: &World) -> Option<String> {
    world.outlook_now().beds?;
    let mut signed = world.books.signed.iter().map(|signed| signed.contract.clone());
    signed.find(|contract| world.outlook_of(contract).beds.is_some())
}

/// A machine that does what this contract wishes for, if it wishes for anything.
fn with_wish(world: &World, contract: &str) -> Option<Vec<PartSpec>> {
    let found = Evening::tonight(world, contract)?.machines(1);
    found.into_iter().next().map(|found| found.place)
}

/// Whether the hall still works for everybody else.
fn is_sober(world: &World, place: &[PartSpec]) -> bool {
    let mut trial = world.clone();
    if trial.apply(bot::rebuild(&trial, place.to_vec())).is_err() {
        return false;
    }
    bot::run_day(&mut trial);
    trial.report().is_some_and(|report| report.delivered * 100 >= report.planned * SOBER)
}

/// A plan and the day it makes.
struct Draft {
    place: Vec<PartSpec>,
    met: usize,
    delivered: u32,
    /// What went worst yesterday is still wrong.
    is_sore: bool,
    /// The fuse blew yesterday, and nothing here looks at it.
    is_blind: bool,
}

/// A bar that shuts when the wires are hot.
pub fn watches_the_fuse(spec: &PartSpec) -> bool {
    matches!(spec.config, Config::Hold(Until::Fuse(_)))
}

/// Plays until the goal is reached or `most` days are over.
pub fn play(airport: Arc<Content>, seed: u64, choice: usize, most: usize) -> Career {
    let mut player = Clumsy::new(seed);
    calendar::play_as(World::career(airport, seed), choice, most, |world| player.settle_in(world))
}
