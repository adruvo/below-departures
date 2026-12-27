//! What would have saved the bags of the day. Everything here was tried: the same day was played once
//! more with it, and it brought more bags. What did not help is not said.

use std::cmp::Reverse;

use serde::{Deserialize, Serialize};

use super::Damage;
use super::trial::{Ease, Trial};
use crate::bag::Nature;
use crate::grid::Cell;
use crate::outlook::Door;
use crate::part::{PartId, PartKind, PartSpec};
use crate::report::Report;
use crate::tip::Tip;
use crate::world::World;

/// Fewer bags than this are chance.
const LEAST: u32 = 5;
/// An advice has to save at least so many percent of the bags it is about.
const WORTH: u32 = 15;
/// The cheaper of two that do nearly the same: so many percent of the best are enough.
const NEARLY: u32 = 85;
/// Seconds that stores are tried with.
const LEADS: [u32; 3] = [12, 30, 60];

#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Idea {
    /// Better belts all the way.
    Belts,
    /// Fast belts in the bends, express between them: long bags slow an express belt that bends.
    Bends,
    /// Stores let go so many seconds sooner.
    Sooner,
    /// Stores where the way goes straight on.
    Room,
    /// A second scanner beside the first.
    Scanner,
    /// Nobody else on their way.
    Apart,
    /// Nothing that was tried helps.
    Nothing,
}

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct Advice {
    pub idea: Idea,
    /// So many bags more on the same day.
    pub gain: u32,
    /// The part to buy, and how many of it.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub part: Option<PartKind>,
    #[serde(default)]
    pub count: u32,
    #[serde(default)]
    pub cost: i64,
    /// For stores.
    #[serde(default)]
    pub seconds: u32,
    /// Where to begin.
    pub place: Cell,
    /// Bends in which long bags hold up an express belt.
    #[serde(default)]
    pub bends: u32,
    /// What a better belt all the way would have brought, when that is not enough to be an advice.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub belts: Option<u32>,
    pub door: Door,
}

/// Something that was tried, and what it brought.
#[derive(Clone, Debug)]
pub struct Tried {
    pub idea: Idea,
    /// What it takes, for ideas that say so.
    pub part: Option<PartKind>,
    pub seconds: u32,
    pub place: Vec<PartSpec>,
    pub cost: i64,
    /// Bags more than on the day as it was.
    pub gain: u32,
}

impl World {
    /// Tries what could have saved most of the bags of the day that has just ended. Takes as long as a
    /// dozen days. `None` when the report asks for nothing that can be tried: a mistake in the plan is
    /// one, and its repair needs no proof.
    pub fn seek_advice(&self) -> Option<Advice> {
        let damage = self.damage_to_try()?;
        let trial = Trial::of(self, &damage.why.flights)?;
        let world = &trial.eve;
        let way = world.parts_on_way(&damage.why);
        let tried = world.try_ideas(&trial, &way);
        let of_belts = tried.iter().filter(|one| one.idea == Idea::Belts);
        let belts = of_belts.map(|one| one.gain).max();
        let place = damage.why.place;
        let bends = world.slow_bends(&way, damage).len() as u32;
        let door = world.door_of(damage);
        let Some(best) = best_of(tried, damage.bags) else {
            let nothing = Idea::Nothing;
            let (gain, part, count, cost, seconds) = (0, None, 0, 0, 0);
            return Some(Advice {
                idea: nothing,
                gain,
                part,
                count,
                cost,
                seconds,
                place,
                bends,
                belts,
                door,
            });
        };
        // What gets better belts begins where the bags stood.
        let is_there = matches!(best.idea, Idea::Belts | Idea::Bends | Idea::Apart);
        let first = best.place.first().filter(|_| !is_there).map_or(place, |spec| spec.cell);
        let Tried { idea, part, seconds, cost, gain, .. } = best;
        let count = best.place.len() as u32;
        Some(Advice { idea, gain, part, count, cost, seconds, place: first, bends, belts, door })
    }

    /// Everything that was tried for the damage the report speaks of.
    pub fn tried(&self) -> Option<Vec<Tried>> {
        let damage = self.damage_to_try()?;
        let trial = Trial::of(self, &damage.why.flights)?;
        Some(trial.eve.try_ideas(&trial, &trial.eve.parts_on_way(&damage.why)))
    }

    fn try_ideas(&self, trial: &Trial, way: &[PartId]) -> Vec<Tried> {
        let more = |all: u32| all.saturating_sub(trial.usual.all);
        let mut tried = self.plans(way);
        tried.retain_mut(|one| {
            let day = trial.with(&one.place, Ease::default());
            one.gain = day.map_or(0, |day| more(day.all));
            one.cost = trial.cost(&one.place);
            day.is_some()
        });
        let specs = way.iter().map(|id| &self.layout.part(*id).spec);
        let mut scanners = specs.filter(|spec| is_scanner(spec.kind));
        if let Some(scanner) = scanners.next() {
            let day = trial.with(&[], Ease { scanners: true });
            // One part alone does not make two of them.
            tried.push(Tried {
                gain: day.map_or(0, |day| more(day.all)),
                ..Tried::new(Idea::Scanner, None, 0, vec![scanner.clone()])
            });
        }
        if self.flights.active().any(|(id, _)| !trial.flights.contains(&id)) {
            let theirs = trial.alone().map_or(0, |day| day.theirs);
            let gain = theirs.saturating_sub(trial.usual.theirs);
            tried.push(Tried { gain, ..Tried::new(Idea::Apart, None, 0, Vec::new()) });
        }
        tried
    }

    /// The report says it from now on.
    pub fn keep_advice(&mut self, advice: Advice) {
        if let Some(report) = &mut self.books.report {
            report.advice = Some(advice);
        }
    }

    /// What the report speaks of, unless it is a mistake in the plan or already mended.
    fn damage_to_try(&self) -> Option<&Damage> {
        let Report { tip: Some(Tip::Loss { damage, .. }), .. } = self.books.report.as_ref()? else {
            return None;
        };
        damage.why.cause.is_about_time().then_some(damage)
    }

    fn plans(&self, way: &[PartId]) -> Vec<Tried> {
        let is_sold = |kind: PartKind| self.books.parts.contains(&kind);
        let mut plans = Vec::new();
        let mut add = |idea, part, seconds, place: Vec<PartSpec>| {
            if !place.is_empty() {
                plans.push(Tried::new(idea, part, seconds, place));
            }
        };
        for kind in [PartKind::FastBelt, PartKind::ExpressBelt] {
            if is_sold(kind) {
                add(Idea::Belts, Some(kind), 0, self.belts_like(way, kind, kind));
            }
        }
        if is_sold(PartKind::FastBelt) && is_sold(PartKind::ExpressBelt) {
            let place = self.belts_like(way, PartKind::FastBelt, PartKind::ExpressBelt);
            add(Idea::Bends, Some(PartKind::FastBelt), 0, place);
        }
        for lead in LEADS {
            add(Idea::Sooner, None, lead, self.sooner(way, lead));
        }
        for is_own in [true, false] {
            let place = self.more_room(way, is_own);
            if place.iter().all(|spec| is_sold(spec.kind)) {
                add(Idea::Room, Some(PartKind::Store), 0, place);
            }
        }
        plans
    }

    /// Bends of express belts, when long bags come round them.
    fn slow_bends(&self, way: &[PartId], damage: &Damage) -> Vec<Cell> {
        let is_long = |id: &u8| {
            let mut bags = self.flights.get(*id).arrivals.iter();
            bags.any(|bag| self.content.bag(bag.kind).nature == Nature::Long)
        };
        if damage.why.flights.iter().any(is_long) { self.bends_on(way) } else { Vec::new() }
    }

    fn door_of(&self, damage: &Damage) -> Door {
        let flights = damage.why.flights.iter().copied();
        let largest = flights.max_by_key(|id| self.flights.get(*id).arrivals.len());
        largest.map_or_else(Door::default, |id| self.door(id))
    }
}

impl Tried {
    fn new(idea: Idea, part: Option<PartKind>, seconds: u32, place: Vec<PartSpec>) -> Self {
        Self { idea, part, seconds, place, cost: 0, gain: 0 }
    }
}

/// The cheapest of those that save nearly as much as the best one. What is only a direction has to save twice
/// as much as what can be bought right away. `None` when nothing is worth it.
fn best_of(mut tried: Vec<Tried>, lost: u32) -> Option<Tried> {
    tried.retain(|one| one.gain >= LEAST && one.gain * 100 >= lost * WORTH);
    let is_exact = |one: &Tried| !matches!(one.idea, Idea::Scanner | Idea::Apart);
    let most_of = |exact: bool| {
        let gains = tried.iter().filter(|one| is_exact(one) == exact).map(|one| one.gain);
        gains.max().unwrap_or(0)
    };
    let is_bought = most_of(true) * 2 >= most_of(false);
    tried.retain(|one| is_exact(one) == is_bought);
    let most = tried.iter().map(|one| one.gain).max()?;
    tried.retain(|one| one.gain * 100 >= most * NEARLY);
    tried.into_iter().min_by_key(|one| (one.cost, Reverse(one.gain)))
}

fn is_scanner(kind: PartKind) -> bool {
    matches!(kind, PartKind::Scanner | PartKind::SecondLook)
}
