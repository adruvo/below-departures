//! The time a bag lost on its way, by what held it up.

use std::collections::BTreeSet;

use serde::{Deserialize, Serialize};

use super::Cause;
use crate::bag::BagId;
use crate::grid::Cell;
use crate::refs::{Ref, Refs};
use crate::save::by_number;

/// So many different things are remembered per bag, the longest ones.
const MOST: usize = 4;

/// A cause at a place, as a bag remembers it.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct Spot {
    pub cause: Cause,
    pub cell: Cell,
    /// Whose bags stand there and hold up the others, where that is what happened.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub flight: Option<u8>,
}

impl Spot {
    /// The one that is named most often, and the first field among equals.
    pub(super) fn most_of(spots: &[Spot]) -> Spot {
        let count = |spot: &Spot| spots.iter().filter(|other| *other == spot).count();
        let most = spots.iter().max_by_key(|spot| (count(spot), std::cmp::Reverse(spot.cell)));
        *most.expect("only asked about some")
    }

    pub const fn new(cause: Cause, cell: Cell) -> Self {
        Self { cause, cell, flight: None }
    }

    pub const fn of(self, flight: u8) -> Self {
        Self { flight: Some(flight), ..self }
    }
}

/// How long a bag stood still because of one thing.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct Wait {
    #[serde(flatten)]
    pub spot: Spot,
    /// Tick of the day it began.
    pub since: u32,
    /// Tick of the day it was last held up.
    pub until: u32,
    pub ticks: u32,
    /// It was still upstairs then and had not even come down.
    #[serde(default)]
    pub upstairs: bool,
}

/// Bags that stand still, what holds them up and for how many ticks.
#[derive(Clone, Copy, Debug)]
pub(crate) struct Stop {
    pub bag: BagId,
    pub spot: Spot,
    pub ticks: u32,
    pub upstairs: bool,
}

/// Everything that held a bag up so far, in the order it happened.
#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize, Default)]
pub struct Waits {
    #[serde(default)]
    all: Vec<Wait>,
}

impl Waits {
    pub fn is_none(&self) -> bool {
        self.all.is_empty()
    }

    pub(crate) fn add(&mut self, spot: Spot, now: u32, ticks: u32, upstairs: bool) {
        if let Some(wait) = self.all.iter_mut().find(|wait| wait.spot == spot) {
            wait.ticks += ticks;
            wait.until = now;
            wait.upstairs |= upstairs;
            return;
        }
        if self.all.len() == MOST {
            let shortest = (0..MOST).min_by_key(|index| self.all[*index].ticks);
            self.all.remove(shortest.unwrap_or_default());
        }
        self.all.push(Wait { spot, since: now, until: now, ticks, upstairs });
    }

    /// Whatever happened before does not matter any more: the bag was waiting anyway.
    pub(crate) fn forget(&mut self) {
        self.all.clear();
    }

    /// What held the bag up within the last ticks.
    pub(crate) fn latest(&self, now: u32, within: u32) -> Option<Spot> {
        let last = self.all.iter().max_by_key(|wait| wait.until);
        last.filter(|wait| wait.until + within >= now).map(|wait| wait.spot)
    }

    /// The longest wait of a kind, if it took that long.
    pub(crate) fn longest(&self, least: u32, is_meant: impl Fn(&Wait) -> bool) -> Option<Wait> {
        let mine = self.all.iter().filter(|wait| wait.ticks >= least && is_meant(wait));
        mine.max_by_key(|wait| (wait.ticks, std::cmp::Reverse(wait.since))).copied()
    }

    /// When it stood still for the first time.
    pub(crate) fn first(&self) -> Option<u32> {
        self.all.iter().map(|wait| wait.since).min()
    }
}

/// What went on around the bags that wait, beyond what each of them remembers.
#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize, Default)]
pub struct Holdups {
    /// Why bags wait upstairs, per hall.
    #[serde(default)]
    halls: Vec<Queue>,
    /// Flights whose early bags stood in the way of other flights today.
    #[serde(default)]
    crowds: BTreeSet<u8>,
}

impl Holdups {
    pub fn is_none(&self) -> bool {
        self.crowds.is_empty() && self.halls.iter().all(|queue| queue.stops.is_empty())
    }

    pub(crate) fn hall(&mut self, hall: usize) -> &mut Queue {
        if self.halls.len() <= hall {
            self.halls.resize(hall + 1, Queue::default());
        }
        &mut self.halls[hall]
    }

    /// The halls have other numbers now.
    pub(crate) fn move_halls(&mut self, numbers: &[Option<u8>], count: usize) {
        self.halls = by_number(std::mem::take(&mut self.halls), numbers, count);
    }

    pub(crate) fn note(&mut self, spot: Spot, held: u8) {
        self.crowds.extend(spot.flight.filter(|flight| *flight != held));
    }

    pub(crate) fn is_crowd(&self, flight: u8) -> bool {
        self.crowds.contains(&flight)
    }
}

/// Why the queue of a hall began, and for how long nothing came down because of that. A queue that
/// has run up like this is still there long after the way is free again, and whoever joins it waits
/// for the same reason.
#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize, Default)]
pub struct Queue {
    stops: Vec<(Spot, u32)>,
}

impl Queue {
    pub(crate) fn clear(&mut self) {
        self.stops.clear();
    }

    /// Nothing comes down now because of something further on.
    pub(crate) fn stop(&mut self, spot: Spot, ticks: u32) {
        match self.stops.last_mut().filter(|(last, _)| *last == spot) {
            Some((_, known)) => *known += ticks,
            None => self.stops.push((spot, ticks)),
        }
    }

    /// What somebody still waits for who has been in the queue for so long.
    pub(crate) fn reason(&self, waited: u32) -> Option<Spot> {
        let mut sum = 0;
        self.stops.iter().find_map(|(spot, ticks)| {
            sum += ticks;
            (sum > waited).then_some(*spot)
        })
    }
}

impl Refs for Waits {
    fn refs(&mut self, see: &mut impl FnMut(Ref) -> bool) -> bool {
        self.all.retain_mut(|wait| wait.spot.refs(see));
        true
    }
}

impl Refs for Holdups {
    fn refs(&mut self, see: &mut impl FnMut(Ref) -> bool) -> bool {
        for queue in &mut self.halls {
            queue.stops.retain_mut(|(spot, _)| spot.refs(see));
        }
        let crowds = std::mem::take(&mut self.crowds).into_iter();
        let still = crowds.filter_map(|mut flight| see(Ref::Flight(&mut flight)).then_some(flight));
        self.crowds = still.collect();
        true
    }
}
