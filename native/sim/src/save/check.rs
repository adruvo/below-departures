//! Whether a save can be played at all. A file can be cut short, changed by hand or written while
//! something was wrong. Whatever a day is reckoned with is looked at here, before anything is built.

use std::collections::BTreeSet;

use crate::books::Books;
use crate::books::endless::MOST_GROWTH;
use crate::content::Content;
use crate::fuse::dark_ticks;
use crate::incident::Effect;
use crate::layout::Layout;
use crate::refs::{Ref, Refs};
use crate::save::{LoadError, Save};
use crate::units::LONGEST_BAG;
use crate::world::Time;

/// A day never lasts longer than so many times what the timetable says, whatever goes wrong.
const LONGEST_DAY: u32 = 4;
/// Nobody comes with more than so many.
const LARGEST_CROWD: u32 = 1000;
/// Nor does more than this happen on one day.
const MOST_EFFECTS: usize = 100;
/// Sums of a career stay far from the end of the numbers.
const MOST: u32 = u32::MAX / 4;

type Checked = Result<(), LoadError>;

fn must(holds: bool, what: &'static str) -> Checked {
    if holds { Ok(()) } else { Err(LoadError::Damaged(what)) }
}

impl Save {
    pub(super) fn check(&mut self, content: &Content) -> Checked {
        let airport = &content.airport;
        let play = &content.play;
        must(self.scenario == play.scenario && self.deal == play.deal, "scenario")?;
        must(self.queues.len() == airport.sources.len(), "queues")?;
        self.check_refs(content)?;
        self.check_time(content)?;
        self.check_bags()?;
        must(self.parts.iter().all(|part| part.spec.accepts(&part.spec.config)), "parts")?;
        self.books.check()
    }

    /// Everything it speaks of is there.
    fn check_refs(&mut self, content: &Content) -> Checked {
        let airport = &content.airport;
        let layout = Layout::new(airport);
        let mut wrong = None;
        self.refs(&mut |one| {
            let (is_there, what) = match one {
                Ref::Flight(id) => (usize::from(*id) < airport.flights.len(), "flights"),
                Ref::Stand(id) => (usize::from(*id) < airport.stands.len(), "stands"),
                Ref::Hall(id) => (usize::from(*id) < airport.sources.len(), "halls"),
                Ref::Parcel(id) => (*id < airport.parcels.len(), "parcels"),
                Ref::Unlock(id) => (*id < airport.unlocks.len(), "unlocks"),
                Ref::Cell(cell) => (layout.index(cell).is_some(), "cells"),
            };
            if !is_there {
                wrong = Some(what);
            }
            true
        });
        wrong.map_or(Ok(()), |what| Err(LoadError::Damaged(what)))
    }

    fn check_time(&self, content: &Content) -> Checked {
        let longest = content.day_ticks() * LONGEST_DAY;
        let is_in_day = |tick: u32| tick <= longest;
        must(self.clock <= MOST && is_in_day(self.now), "time")?;
        must(self.time == Time::Day || (self.now == 0 && self.bags.is_empty()), "time")?;
        must(self.fuse.dark <= dark_ticks(content, self.fuse.blown), "fuse")?;
        let is_possible = |effect: &Effect| match *effect {
            Effect::Later { from, delay, .. } => is_in_day(from) && is_in_day(delay),
            Effect::StopBelt { at: from, until, .. } | Effect::CloseDesks { from, until, .. } => {
                is_in_day(from) && is_in_day(until)
            }
            Effect::CloseRoad { road, from, until } => {
                usize::from(road) < content.airport.tunnels.len()
                    && is_in_day(from)
                    && is_in_day(until)
            }
            Effect::Crowd { at, bags, .. } => is_in_day(at) && bags <= LARGEST_CROWD,
            Effect::Fewer { from, bags, .. } => is_in_day(from) && bags <= LARGEST_CROWD,
            Effect::Sooner { from, by, .. } => is_in_day(from) && is_in_day(by),
            Effect::Carry { until, most, ref bags, .. } => {
                let is_real = |bag: &crate::bag::Bag| {
                    bag.serial < self.next_serial && (1..=LONGEST_BAG).contains(&bag.length)
                };
                is_in_day(until) && most <= LARGEST_CROWD && bags.iter().all(is_real)
            }
            Effect::Rush { until, .. }
            | Effect::Sit { until, .. }
            | Effect::Spare { until, .. } => is_in_day(until),
            Effect::Power { percent, until } => is_in_day(until) && percent <= 200,
            Effect::OtherGate { .. }
            | Effect::Bring { .. }
            | Effect::Money { .. }
            | Effect::Stamps { .. }
            | Effect::Flag { .. } => true,
        };
        must(self.effects.len() <= MOST_EFFECTS, "effects")?;
        must(self.effects.iter().all(|active| is_possible(&active.effect)), "effects")?;
        let ends: Vec<u32> = self.incidents.iter().filter_map(|one| Some(one.rings?.1)).collect();
        must(ends.into_iter().all(is_in_day), "incidents")?;
        // The day lasts that much longer, and still has to end in time.
        let delay = |active: &crate::incident::Active| match active.effect {
            Effect::Later { delay, .. } => delay,
            _ => 0,
        };
        let delay: u32 = self.effects.iter().map(delay).sum();
        must(delay <= longest - content.day_ticks(), "effects")
    }

    fn check_bags(&self) -> Checked {
        let mut numbers = self.bags.iter().map(|bag| bag.serial);
        must(numbers.clone().is_sorted_by(|a, b| a < b), "numbers of bags")?;
        must(numbers.next_back().is_none_or(|last| last < self.next_serial), "numbers of bags")?;
        must(self.next_serial <= MOST, "numbers of bags")?;
        let is_sane = |length: i32| (1..=LONGEST_BAG).contains(&length);
        must(self.bags.iter().all(|bag| is_sane(bag.length)), "length of a bag")?;
        must(self.bags.iter().all(|bag| bag.born <= self.now), "age of a bag")
    }
}

impl Books {
    fn check(&self) -> Checked {
        must((1..=MOST).contains(&self.day), "day")?;
        must(self.endless.growth <= MOST_GROWTH, "growth")?;
        let groups: BTreeSet<usize> = self.groups.iter().copied().collect();
        must(groups.len() == self.groups.len(), "unlocks")
    }

    /// Contracts and works that the game no longer has. Whatever else there is goes on without them.
    pub(crate) fn forget_unknown(&mut self, content: &Content) {
        self.signed.retain(|signed| content.contract(&signed.contract).is_some());
        self.offers.retain(|id| content.contract(id).is_some());
        self.works.retain(|id| content.work(id).is_some());
    }
}
