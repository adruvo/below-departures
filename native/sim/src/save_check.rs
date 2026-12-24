//! Whether a save can be played at all. A file can be cut short, changed by hand or written while
//! something was wrong. Whatever a day is reckoned with is looked at here, before anything is built.

use std::collections::BTreeSet;

use crate::campaign::{Books, Mode};
use crate::content::Content;
use crate::endless::MOST_GROWTH;
use crate::fuse::DARK_TICKS;
use crate::layout::Layout;
use crate::refs::{Ref, Refs};
use crate::save::{LoadError, Save};
use crate::trouble::Trouble;
use crate::units::LONGEST_BAG;
use crate::world::Time;

/// A day never lasts longer than so many times what the timetable says, whatever goes wrong.
const LONGEST_DAY: u32 = 4;
/// No team is bigger.
const MOST_PLAYERS: u32 = 1000;
/// Sums of a career stay far from the end of the numbers.
const MOST: u32 = u32::MAX / 4;

type Checked = Result<(), LoadError>;

fn must(holds: bool, what: &'static str) -> Checked {
    if holds { Ok(()) } else { Err(LoadError::Damaged(what)) }
}

impl Save {
    pub(crate) fn check(&self, content: &Content) -> Checked {
        let airport = &content.airport;
        must(self.parcels.len() == airport.parcels.len(), "parcels")?;
        must(self.queues.len() == airport.sources.len(), "queues")?;
        self.check_refs(content)?;
        self.check_time(content)?;
        self.check_bags()?;
        must(self.parts.iter().all(|part| part.spec.accepts(&part.spec.config)), "parts")?;
        self.books.check(content)
    }

    /// Every flight, stand, hall and cell it speaks of is there.
    fn check_refs(&self, content: &Content) -> Checked {
        let airport = &content.airport;
        let layout = Layout::new(airport);
        let mut wrong = None;
        let mut see = |one: Ref| {
            let (is_there, what) = match one {
                Ref::Flight(id) => (usize::from(id) < airport.flights.len(), "flights"),
                Ref::Stand(id) => (usize::from(id) < airport.stands.len(), "stands"),
                Ref::Hall(id) => (usize::from(id) < airport.sources.len(), "halls"),
                Ref::Cell(cell) => (layout.index(cell).is_some(), "cells"),
            };
            if !is_there {
                wrong = Some(what);
            }
        };
        self.flights.values().for_each(|flight| see(Ref::Stand(flight.stand)));
        self.parts.iter().for_each(|part| part.spec.refs(&mut see));
        self.lines.iter().for_each(|line| line.start.refs(&mut see));
        self.log.iter().for_each(|logged| logged.command.refs(&mut see));
        self.failing.map(|failing| failing.cell).refs(&mut see);
        self.bags.refs(&mut see);
        self.trouble.refs(&mut see);
        self.holdups.refs(&mut see);
        self.books.refs(&mut see);
        self.wishes.refs(&mut see);
        wrong.map_or(Ok(()), |what| Err(LoadError::Damaged(what)))
    }

    fn check_time(&self, content: &Content) -> Checked {
        let longest = content.day_ticks() * LONGEST_DAY;
        let is_in_day = |tick: u32| tick <= longest;
        must(self.clock <= MOST && is_in_day(self.now), "time")?;
        must(self.time == Time::Day || (self.now == 0 && self.bags.is_empty()), "time")?;
        must(self.fuse.dark <= DARK_TICKS, "fuse")?;
        let is_possible = match self.trouble {
            None | Some(Trouble::GateChange { .. }) => true,
            // The day lasts that much longer, and still has to end in time.
            Some(Trouble::Fog { from, delay }) => {
                is_in_day(from) && delay <= longest - content.day_ticks()
            }
            Some(Trouble::Motor { at: from, until } | Trouble::Strike { from, until, .. }) => {
                is_in_day(from) && is_in_day(until)
            }
            Some(Trouble::Team { at, bags, .. }) => is_in_day(at) && bags <= MOST_PLAYERS,
        };
        must(is_possible, "trouble")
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
    fn check(&self, content: &Content) -> Checked {
        let airport = &content.airport;
        let is_its_day = match self.mode {
            Mode::Daily { date } => airport.date == Some(date),
            Mode::Career | Mode::Guest => airport.date.is_none(),
        };
        must(is_its_day, "mode")?;
        must((1..=MOST).contains(&self.day), "day")?;
        must(self.growth <= MOST_GROWTH, "growth")?;
        let groups: BTreeSet<usize> = self.groups.iter().copied().collect();
        let are_known = groups.iter().all(|group| *group < airport.unlocks.len());
        must(are_known && groups.len() == self.groups.len(), "unlocks")
    }

    /// Contracts and works that the game no longer has. Whatever else there is goes on without them.
    pub(crate) fn forget_unknown(&mut self, content: &Content) {
        self.signed.retain(|signed| content.contract(&signed.contract).is_some());
        self.offers.retain(|id| content.contract(id).is_some());
        self.works.retain(|id| content.work(id).is_some());
    }
}
