//! Whether the advice of the evening helps: what the page said before anybody tried it, what it says now, and
//! what each of them brings on the same day.

use std::fmt::{self, Display, Formatter};
use std::sync::Arc;
use std::time::{Duration, Instant};

use sim::cause::{Cause, Idea, Tried};
use sim::content::Content;
use sim::part::PartKind;
use sim::tip::Tip;
use sim::world::World;

use crate::calendar;
use crate::clumsy::Clumsy;

const MOST: usize = 14;
/// Bags that count as help.
const HELP: u32 = 5;

/// The advice of one evening.
#[derive(Clone, Debug)]
pub struct Said {
    pub day: u32,
    pub cause: Cause,
    pub bags: u32,
    /// What the words asked for without a trial, and what it brings. `None` where they said nothing one
    /// can do.
    pub before: (Option<Idea>, u32),
    pub now: (Idea, u32),
    pub took: Duration,
}

impl Said {
    /// Nothing is advised that did not bring more bags.
    pub fn is_true(&self) -> bool {
        self.now.0 == Idea::Nothing || self.now.1 >= HELP
    }
}

impl Display for Said {
    fn fmt(&self, out: &mut Formatter<'_>) -> fmt::Result {
        let Self { day, cause, bags, before, now, took } = self;
        write!(out, "day {day}: {bags} by {cause:?}, before {before:?}, now {now:?}, {took:.1?}")
    }
}

/// An average player's career, with what is said after every day.
pub fn career(content: Arc<Content>, seed: u64) -> Vec<Said> {
    let mut player = Clumsy::new(seed);
    let mut said = Vec::new();
    calendar::play_as(World::career(content, seed), 0, MOST, |world| {
        said.extend(of_evening(world));
        player.settle_in(world);
    });
    said
}

pub fn of_evening(world: &World) -> Option<Said> {
    let report = world.report()?;
    let Some(Tip::Loss { damage, again, proof }) = &report.tip else { return None };
    let start = Instant::now();
    let advice = world.seek_advice()?;
    let took = start.elapsed();
    let is_crowded = proof.traffic.peak > proof.takes;
    let idea = asked_before(world, damage.why.cause, damage.why.place, *again > 0, is_crowded);
    let tried = world.tried()?;
    let gain = idea.map_or(0, |idea| gain_of(world, &tried, idea));
    let (day, cause, bags) = (report.day, damage.why.cause, damage.bags);
    Some(Said { day, cause, bags, before: (idea, gain), now: (advice.idea, advice.gain), took })
}

/// What the old words asked for, see REPAIR_ in the texts.
fn asked_before(
    world: &World,
    cause: Cause,
    place: sim::grid::Cell,
    is_again: bool,
    is_crowded: bool,
) -> Option<Idea> {
    let kind = world.layout.part_at(place).map(|part| part.spec.kind);
    match cause {
        Cause::TooSlow if matches!(kind, Some(PartKind::Scanner | PartKind::SecondLook)) => {
            Some(Idea::Scanner)
        }
        // "The belt itself is quick enough", and a better one for sale beside it.
        Cause::TooSlow if !is_crowded => Some(Idea::Belts),
        Cause::TooSlow if is_again => Some(Idea::Apart),
        Cause::TooSlow | Cause::LongWay | Cause::ExitFull | Cause::Circle => Some(Idea::Belts),
        Cause::HeldTooLong => Some(Idea::Sooner),
        Cause::RackFull | Cause::ShutGate | Cause::TooEarly | Cause::RingFull => Some(Idea::Room),
        Cause::RackMixed => Some(Idea::Apart),
        _ => None,
    }
}

/// What it brings to do it with the best that is sold, as the words said.
fn gain_of(world: &World, tried: &[Tried], idea: Idea) -> u32 {
    let best = [PartKind::ExpressBelt, PartKind::FastBelt];
    let best = best.into_iter().find(|kind| world.books.parts.contains(kind));
    let mine = tried.iter().filter(|one| one.idea == idea);
    let mine = mine.filter(|one| idea != Idea::Belts || one.part == best);
    mine.map(|one| one.gain).max().unwrap_or(0)
}

/// Evenings with an advice that helps, of all evenings with an advice, before and now.
pub fn sum_up(all: &[Said]) -> String {
    let before = all.iter().filter(|said| said.before.0.is_some());
    let helped = before.clone().filter(|said| said.before.1 >= HELP).count();
    let now = all.iter().filter(|said| said.now.0 != Idea::Nothing);
    let helps = now.clone().filter(|said| said.now.1 >= HELP).count();
    let (before, now) = (before.count(), now.count());
    format!("before {helped} of {before} help, now {helps} of {now}, {} evenings", all.len())
}
