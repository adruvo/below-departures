//! The cause of a lost bag, and all of the day added up.

use std::cmp::Reverse;
use std::collections::BTreeMap;

use serde::{Deserialize, Serialize};

use super::{Cause, Fault, Spot};
use crate::bag::{Bag, BagId};
use crate::event::Loss;
use crate::grid::Cell;
use crate::units::seconds;
use crate::world::World;

/// A bag that stood still for so long was late because of that, whatever else happened to it.
const LONG_WAIT: u32 = seconds(5);
const SHORT_WAIT: u32 = seconds(1);

/// A bag that has just left without its plane.
#[derive(Clone, Debug)]
pub struct Gone {
    pub bag: Bag,
    pub reason: Loss,
    /// Where somebody picked it up.
    pub cell: Cell,
}

/// Why a bag was lost, where the mistake is, and since when it was there.
#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct Verdict {
    pub cause: Cause,
    pub place: Cell,
    /// Tick of the day.
    pub since: u32,
    /// Flights to name: those that cannot get through, else those that lost bags.
    pub flights: Vec<u8>,
    pub halls: Vec<u8>,
    pub gate: Option<u8>,
}

/// All bags of a day that were lost through one cause in one place.
#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct Damage {
    #[serde(flatten)]
    pub why: Verdict,
    pub bags: u32,
    /// In fees, see [`Loss::weight`].
    pub cost: u32,
}

impl Damage {
    /// Adds a lost bag to the list of the day.
    pub(crate) fn count(list: &mut Vec<Damage>, why: &Verdict, reason: Loss) {
        let same =
            |damage: &&mut Damage| (damage.why.cause, damage.why.place) == (why.cause, why.place);
        let Some(known) = list.iter_mut().find(same) else {
            list.push(Damage { why: why.clone(), bags: 1, cost: reason.weight() });
            return;
        };
        known.bags += 1;
        known.cost += reason.weight();
        known.why.since = known.why.since.min(why.since);
        for (all, more) in
            [(&mut known.why.flights, &why.flights), (&mut known.why.halls, &why.halls)]
        {
            all.extend(more);
            all.sort_unstable();
            all.dedup();
        }
        known.why.gate = known.why.gate.filter(|gate| Some(*gate) == why.gate);
    }
}

/// The dearest first. One cause in many places counts as one: whoever did not think of prams has a
/// pram in every rack. A mistake in the plan counts twice: it is the one that surely is one, and
/// others that crowd behind it often have a name of their own.
pub(crate) fn sort(damages: &mut [Damage]) {
    let mut sums: BTreeMap<Cause, u32> = BTreeMap::new();
    for damage in damages.iter() {
        let weight = if damage.why.cause.is_plan() { 2 } else { 1 };
        *sums.entry(damage.why.cause).or_default() += damage.cost * weight;
    }
    damages.sort_by_key(|damage| {
        let Damage { why, cost, .. } = damage;
        (Reverse(sums[&why.cause]), why.cause, Reverse(*cost), why.place)
    });
}

impl World {
    /// The damage of the day up to now, together with bags below that are too late for their
    /// plane. The dearest comes first.
    pub fn damages_so_far(&mut self) -> Vec<Damage> {
        self.know();
        let mut damages = self.books.today.damages.clone();
        for (id, cell) in self.places() {
            let bag = self.bags.get(id);
            if self.flights.is_late(bag.flight) {
                let gone = Gone { bag: bag.clone(), reason: Loss::Late, cell };
                Damage::count(&mut damages, &self.judge(&gone), Loss::Late);
            }
        }
        sort(&mut damages);
        damages
    }

    /// Says why a bag was lost.
    pub(crate) fn judge_loss(&mut self, gone: &Gone) -> Verdict {
        self.know();
        self.judge(gone)
    }

    fn judge(&self, gone: &Gone) -> Verdict {
        let Gone { bag, reason, cell } = gone;
        let spoiled = |cause: Cause| {
            let (place, since) = bag.harm.map_or((*cell, bag.born), |harm| (harm.cell, harm.at));
            self.verdict(bag, Spot { cause, cell: place }, since)
        };
        match reason {
            Loss::TooWide => return spoiled(Cause::TooWide),
            Loss::Broken => return spoiled(Cause::Broken),
            Loss::Upset => return spoiled(Cause::Upset),
            Loss::Burst => return spoiled(Cause::Burst),
            Loss::Incident => return spoiled(Cause::Opened),
            _ => {}
        }
        let ended_wrong = !matches!(reason, Loss::Late);
        // A bag that is late did not come before its gate was called.
        let is_late = self.flights.is_late(bag.flight);
        let applies = |fault: &Fault| {
            !fault.partial || (ended_wrong && !(is_late && fault.cause == Cause::TooEarly))
        };
        if let Some(fault) = self.mistake_for(bag).filter(applies) {
            let since = bag.waits.worst(0).map_or(bag.born, |wait| wait.since);
            return self.name_fault(&fault, since);
        }
        let stand = self.flights.get(bag.flight).stand;
        let gate = self.content.airport.stands[usize::from(stand)].cell;
        let here = |cause: Cause| self.verdict(bag, Spot { cause, cell: *cell }, bag.born);
        match reason {
            Loss::WrongPlane | Loss::WrongChute if *cell == gate => {
                // The next plane may be loading already.
                if is_late {
                    return self.judge_late(bag, *cell);
                }
                let wait = bag.waits.broke(LONG_WAIT);
                wait.map_or_else(|| here(Cause::TooEarly), |wait| self.by_wait(bag, wait))
            }
            Loss::WrongPlane | Loss::WrongChute | Loss::GivenUp => here(Cause::SentAway),
            Loss::Unscreened => here(Cause::NotScreened),
            _ => self.judge_late(bag, *cell),
        }
    }

    /// The plan is fine, but the bag was not in time.
    pub(super) fn judge_late(&self, bag: &Bag, cell: Cell) -> Verdict {
        let is_inside = self.layout.kind_at(cell).is_some_and(|kind| kind.is_store());
        if is_inside {
            return self.verdict(bag, Spot { cause: Cause::HeldTooLong, cell }, bag.born);
        }
        // Bags crowd at a gate when their second way there is broken.
        let is_crowd = |wait: &super::Wait| {
            let beside = self.known().and_then(|known| known.beside(bag));
            wait.spot.cause == Cause::TooEarly && beside.is_some()
        };
        // Who stood there before the gate opened had the whole boarding time after it.
        let open = self.flights.get(bag.flight).open;
        let is_over = |wait: &super::Wait| wait.spot.cause == Cause::TooEarly && wait.until <= open;
        let is_reason = |wait: &super::Wait| !is_crowd(wait) && !is_over(wait);
        if let Some(wait) = bag.waits.broke(LONG_WAIT).filter(is_reason) {
            return self.by_wait(bag, wait);
        }
        // With half of the ways closed the other half is always too slow.
        let nearby = self.known().and_then(|known| known.near(bag));
        if let Some(fault) = nearby {
            return self.name_fault(fault, bag.born);
        }
        let of_wait = |least: u32| {
            let broke = bag.waits.broke(least).filter(|wait| !is_over(wait));
            broke.or_else(|| bag.waits.was_busy(least)).map(|wait| self.by_wait(bag, wait))
        };
        let kept = || {
            let spot = Spot { cause: Cause::HeldTooLong, cell: bag.kept? };
            Some(self.verdict(bag, spot, open))
        };
        let opening = self.content.airport.sources[usize::from(bag.source)].cell;
        of_wait(LONG_WAIT).or_else(kept).or_else(|| of_wait(SHORT_WAIT)).unwrap_or_else(|| {
            self.verdict(bag, Spot { cause: Cause::LongWay, cell: opening }, bag.born)
        })
    }

    fn by_wait(&self, bag: &Bag, wait: super::Wait) -> Verdict {
        let same = |fault: &&Fault| (fault.cause, fault.cell) == (wait.spot.cause, wait.spot.cell);
        match self.known().and_then(|known| known.faults.iter().find(same)) {
            Some(fault) => self.name_fault(fault, wait.since),
            None => self.verdict(bag, wait.spot, wait.since),
        }
    }

    /// Writes down why bags did not get to a plane that closes right now.
    pub(crate) fn keep_mistakes(&mut self) {
        let now = self.flights.now;
        let closing: Vec<u8> = (self.flights.active())
            .filter(|(_, flight)| flight.close == now)
            .map(|(id, _)| id)
            .collect();
        if closing.is_empty() {
            return;
        }
        self.know();
        let left: Vec<BagId> = self.bags.ids().collect();
        for id in left {
            let bag = self.bags.get(id);
            if closing.contains(&bag.flight) {
                let mistake = self.known().and_then(|known| known.of_bag(bag)).cloned();
                self.bags.get_mut(id).mistake = mistake.map(Box::new);
            }
        }
    }

    /// The fault in the plan that this very bag ran into.
    fn mistake_for(&self, bag: &Bag) -> Option<Fault> {
        if self.flights.is_late(bag.flight) {
            return bag.mistake.as_deref().cloned();
        }
        self.known()?.of_bag(bag).cloned()
    }

    fn name_fault(&self, fault: &Fault, since: u32) -> Verdict {
        Verdict {
            cause: fault.cause,
            place: fault.cell,
            since,
            flights: fault.flights.clone(),
            halls: fault.halls.clone(),
            gate: fault.gate,
        }
    }

    fn verdict(&self, bag: &Bag, spot: Spot, since: u32) -> Verdict {
        Verdict {
            cause: spot.cause,
            place: spot.cell,
            since,
            flights: vec![bag.flight],
            halls: vec![bag.source],
            gate: Some(self.flights.get(bag.flight).stand),
        }
    }
}
