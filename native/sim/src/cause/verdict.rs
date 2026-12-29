//! The cause of a lost bag, and all of the day added up.

use std::cmp::Reverse;
use std::collections::{BTreeMap, BTreeSet};

use serde::{Deserialize, Serialize};

use super::{Cause, Fault, Spot, Wait};
use crate::bag::{Bag, BagId};
use crate::event::Loss;
use crate::grid::Cell;
use crate::part::{Config, LONGEST_LEAD};
use crate::units::{TICKS_PER_SECOND, seconds};
use crate::world::World;

/// A bag that stood still for so long was late because of that, whatever else happened to it.
const LONG_WAIT: u32 = seconds(5);
const SHORT_WAIT: u32 = seconds(1);
/// Bags let go so many seconds before they need to be are still no crowd at their gate.
const SPARE: u32 = 5;
/// How much more a mistake counts than what others suffer behind it. Late bags that stay count even more: they
/// take the place of all who come after them, and one more exit is all it takes.
const PLAN: u32 = 2;
const STAYS: u32 = 2;
/// Something in the way is blamed before something slow unless it cost this many times less.
const MOSTLY: u32 = 2;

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
    /// The gate the bags got to instead, or could leave from.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub other: Option<u8>,
    /// See [`Fault::also`].
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub also: Vec<(u8, Cell)>,
    /// How long the way from that place to the gate is, or how long before the gate opens a store
    /// has to let bags go.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub seconds: Option<u32>,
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
        known.why.other = known.why.other.filter(|gate| Some(*gate) == why.other);
        known.why.seconds = known.why.seconds.max(why.seconds);
    }
}

/// The dearest first. One cause in many places counts as one: whoever did not think of prams has a
/// pram in every rack. A mistake in the plan counts twice: it is the one that surely is one, and
/// others that crowd behind it often have a name of their own.
pub(crate) fn sort(damages: &mut [Damage]) {
    let mut sums: BTreeMap<Cause, u32> = BTreeMap::new();
    for damage in damages.iter() {
        let weight = match damage.why.cause {
            Cause::MissedBags => STAYS,
            cause if cause.is_plan() => PLAN,
            _ => 1,
        };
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

    /// The player has just changed the hall. Mistakes that cost bags today and are gone now need no
    /// advice any more. About flights that have left nothing can be said.
    pub(crate) fn note_mended(&mut self) {
        self.books.today.changed = Some(self.flights.now);
        self.know();
        let told = self.known().into_iter().flat_map(|known| known.told());
        let wrong: BTreeSet<u8> = told.flat_map(|fault| fault.flights.iter().copied()).collect();
        // Another mistake may wait for them behind the one that is gone.
        let is_open = |id: &u8| self.flights.is_late(*id) || wrong.contains(id);
        let mut damages = std::mem::take(&mut self.books.today.damages);
        for damage in damages.iter_mut().filter(|damage| damage.why.cause.is_plan()) {
            if !damage.why.flights.iter().any(is_open) {
                damage.why.cause = Cause::Mended;
            }
        }
        self.books.today.damages = damages;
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
            self.verdict(bag, Spot::new(cause, place), since)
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
            return self.name_fault(&fault, bag.waits.first().unwrap_or(bag.born));
        }
        // No rule leads a bag to its gate any more when the plane has left. Wherever it ends then,
        // it did not get there in time.
        if is_late {
            return self.judge_late(bag);
        }
        let stand = self.flights.get(bag.flight).stand;
        let gate = self.content.airport.stands[usize::from(stand)].cell;
        match reason {
            Loss::WrongPlane | Loss::WrongChute if *cell == gate => self.judge_early(bag, gate),
            Loss::WrongPlane | Loss::WrongChute | Loss::GivenUp => {
                let passed = |wait: &Wait| wait.spot.cause == Cause::ExitFull;
                if let Some(wait) = bag.waits.longest(1, passed) {
                    return self.by_wait(bag, wait);
                }
                let other = self.layout.part_at(*cell).and_then(|part| match part.spec.config {
                    Config::Fixed(stand) => Some(stand),
                    _ => None,
                });
                let is_mended = self.books.today.changed.is_some_and(|at| at >= bag.born);
                let cause = if is_mended { Cause::Mended } else { Cause::Strayed };
                let seen = self.verdict(bag, Spot::new(cause, *cell), bag.born);
                Verdict { other, ..seen }
            }
            Loss::Unscreened => self.verdict(bag, Spot::new(Cause::NotScreened, *cell), bag.born),
            _ => self.judge_late(bag),
        }
    }

    /// The bag was at the right gate while another plane stood there.
    fn judge_early(&self, bag: &Bag, gate: Cell) -> Verdict {
        if let Some(store) = self.known().and_then(|known| known.blind_store(bag.flight, None)) {
            return self.name_fault(store, bag.born);
        }
        let is_other = |wait: &Wait| wait.spot.cause.is_break() && !is_shut(wait);
        match bag.waits.longest(LONG_WAIT, is_other) {
            Some(wait) => self.by_wait(bag, wait),
            None => self.verdict(bag, Spot::new(Cause::TooEarly, gate), bag.born),
        }
    }

    /// The plan is fine, but the bag was not in time: what held it up for the longest time on its
    /// way, or what it waited for in a store.
    pub(super) fn judge_late(&self, bag: &Bag) -> Verdict {
        if let Some(why) = self.judge_store(bag) {
            return why;
        }
        // Bags crowd at a gate when their second way there is broken.
        let is_mine = |wait: &Wait| is_shut(wait) && wait.spot.flight == Some(bag.flight);
        let is_crowd = |wait: &Wait| {
            is_mine(wait) && self.known().and_then(|known| known.beside(bag)).is_some()
        };
        // Who stood below before the gate opened had the whole boarding time after it.
        let open = self.flights.get(bag.flight).open;
        let is_over = |wait: &Wait| is_mine(wait) && wait.until <= open && !wait.upstairs;
        let broke = |least: u32| {
            let is_reason = |wait: &Wait| wait.spot.cause.is_break() && !is_over(wait);
            bag.waits.longest(least, is_reason)
        };
        let is_busy = |wait: &Wait| !wait.spot.cause.is_break() && !self.is_easy(wait.spot);
        let busy = |least: u32| bag.waits.longest(least, is_busy);
        let most = busy(LONG_WAIT).map_or(0, |wait| wait.ticks);
        if let Some(wait) =
            broke(LONG_WAIT).filter(|wait| !is_crowd(wait) && wait.ticks * MOSTLY >= most)
        {
            return self.by_wait(bag, wait);
        }
        // With half of the ways closed the other half is always too slow.
        let nearby = self.known().and_then(|known| known.near(bag));
        if let Some(fault) = nearby {
            return self.name_fault(fault, bag.born);
        }
        let of_wait = |least: u32| broke(least).or_else(|| busy(least));
        if let Some(wait) = busy(LONG_WAIT).or_else(|| of_wait(SHORT_WAIT)) {
            return self.by_wait(bag, wait);
        }
        // Nothing else is known, so the hall is named after all.
        if let Some(wait) = bag.waits.longest(LONG_WAIT, |wait| !is_over(wait)) {
            return self.by_wait(bag, wait);
        }
        let opening = self.content.airport.sources[usize::from(bag.source)].cell;
        let seconds = self.ticks_from(opening, bag.flight).map(in_seconds);
        Verdict { seconds, ..self.verdict(bag, Spot::new(Cause::LongWay, opening), bag.born) }
    }

    /// A bag that waited in a store for its gate, and was let go too late for the way that was left.
    /// The store can let go sooner. Where even the longest head start is too short, what is behind
    /// the store takes too long.
    fn judge_store(&self, bag: &Bag) -> Option<Verdict> {
        let held = bag.held?;
        let flight = self.flights.get(bag.flight);
        let lead = self.layout.part_at(held.cell).map_or(0, |part| part.spec.lead());
        let left = held.left.unwrap_or(flight.close);
        let way = self.ticks_from(held.cell, bag.flight)?;
        let missing = (left + way).checked_sub(flight.close).filter(|missing| *missing > 0)?;
        let stood = |wait: &Wait| wait.spot.cause.is_break() && !is_shut(wait);
        if let Some(wait) = bag.waits.longest(LONG_WAIT, stood) {
            return Some(self.by_wait(bag, wait));
        }
        let since = flight.open.saturating_sub(seconds(lead));
        let sooner = lead + in_seconds(missing);
        // Letting go sooner makes up for the way. It does not get more bags through one belt.
        let is_way = sooner <= in_seconds(way) + SPARE;
        if !is_way && let Some(cell) = self.slow_belt_from(held.cell, bag.flight) {
            return Some(self.verdict(bag, Spot::new(Cause::TooSlow, cell), since));
        }
        if sooner <= LONGEST_LEAD {
            let why = self.verdict(bag, Spot::new(Cause::HeldTooLong, held.cell), since);
            return Some(Verdict { seconds: Some(sooner), ..why });
        }
        Some(match bag.waits.longest(SHORT_WAIT, |_| true) {
            Some(wait) => self.by_wait(bag, wait),
            None => self.verdict(bag, Spot::new(Cause::TooSlow, held.cell), since),
        })
    }

    pub(super) fn by_wait(&self, bag: &Bag, wait: Wait) -> Verdict {
        let same = |fault: &&Fault| (fault.cause, fault.cell) == (wait.spot.cause, wait.spot.cell);
        if let Some(fault) = self.known().and_then(|known| known.faults.iter().find(same)) {
            return self.name_fault(fault, wait.since);
        }
        let Some(blocker) = wait.spot.flight else {
            return self.verdict(bag, wait.spot, wait.since);
        };
        // A flight that only stands in its own way would be in time if more of its bags got through
        // while the plane boards.
        let opening = self.content.airport.sources[usize::from(bag.source)].cell;
        let start = bag.held.map_or(opening, |held| held.cell);
        // Before its gate opens nothing gets through, however fast the belt is.
        let is_boarding = self.flights.get(blocker).open <= self.flights.now;
        let is_alone = is_boarding && blocker == bag.flight && !self.holdups.is_crowd(blocker);
        if is_alone && let Some(cell) = self.slow_belt_from(start, bag.flight) {
            return self.verdict(bag, Spot::new(Cause::TooSlow, cell), wait.since);
        }
        if is_shut(&wait)
            && let Some(store) = self.known().and_then(|known| known.blind_store(blocker, None))
        {
            return self.name_fault(store, wait.since);
        }
        // Those who stand in the way are named, not those who stand behind them.
        let flight = self.flights.get(blocker);
        let mut halls: Vec<u8> = flight.arrivals.iter().map(|bag| bag.source).collect();
        halls.sort_unstable();
        halls.dedup();
        let why = self.verdict(bag, wait.spot, wait.since);
        Verdict { flights: vec![blocker], halls, gate: Some(flight.stand), ..why }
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
            other: fault.other,
            also: fault.also.clone(),
            seconds: None,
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
            other: None,
            also: Vec::new(),
            seconds: None,
        }
    }
}

fn is_shut(wait: &Wait) -> bool {
    wait.spot.cause == Cause::ShutGate
}

/// Rounded up: a second too little is a bag too late.
const fn in_seconds(ticks: u32) -> u32 {
    ticks.div_ceil(TICKS_PER_SECOND)
}
