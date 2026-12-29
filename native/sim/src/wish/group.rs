//! Wishes that need more than one bag: the order and the hour of loading, how the bags spread over
//! the belts, what the hall draws and where nothing may stand.

use super::ledger::{House, Load, Watched, Wishes};
use super::{Breach, Slip, Who, Wish};
use crate::bag::BagKind;
use crate::flight::Flights;
use crate::grid::Cell;
use crate::layout::Layout;
use crate::units::{TICKS_PER_SECOND, seconds};

/// How many of the bags of a flight are of a kind.
fn planned(flights: &Flights, flight: u8, kind: BagKind) -> usize {
    let arrivals = &flights.get(flight).arrivals;
    arrivals.iter().filter(|arrival| arrival.kind == kind).count()
}

/// So many bags are so many percent.
fn share(planned: usize, percent: u32) -> usize {
    (planned * percent as usize).div_ceil(100)
}

pub(super) fn breach(slip: Slip, load: &Load) -> Breach {
    let bag = Who { serial: load.serial, kind: load.kind, flight: load.flight };
    Breach { bag: Some(bag), ..Breach::new(slip, load.gate, load.at) }
}

impl Watched {
    /// Bags of a flight in the order they were loaded.
    pub(super) fn loads_of(&self, flight: u8) -> impl DoubleEndedIterator<Item = &Load> + Clone {
        self.loads.iter().filter(move |load| load.flight == flight)
    }

    /// The last of `loads` has just got in. What is wrong with that, if anything.
    pub(super) fn look_at_last_load(&self, flights: &Flights) -> Option<Breach> {
        let load = self.loads.last()?;
        match &self.wish {
            Wish::Together { percent, seconds: most } => {
                let in_time = self.in_time(load.flight, *most);
                let is_over = self.loads_of(load.flight).count() > in_time;
                let is_short = in_time < share(flights.get(load.flight).arrivals.len(), *percent);
                let short = || breach(Slip::Scattered, load).count(in_time as u32);
                (is_over && is_short).then(short)
            }
            Wish::NeckAndNeck { percent, seconds: most } => {
                let mine = self.reached(flights, load.flight, *percent)?;
                let other = self.flights.iter().find(|flight| **flight != load.flight)?;
                let other = self.reached(flights, *other, *percent)?;
                let after = mine.at - other.at;
                let is_now = mine.serial == load.serial && after > seconds(*most);
                let count = after.div_ceil(TICKS_PER_SECOND);
                is_now.then(|| breach(Slip::Behind, load).count(count))
            }
            Wish::FirstIn { bag, percent } if load.kind != *bag => {
                let all = planned(flights, load.flight, *bag);
                let inside = self.loads_of(load.flight).filter(|load| load.kind == *bag).count();
                let is_early = inside < share(all, *percent);
                let count = (inside * 100 / all.max(1)) as u32;
                is_early.then(|| breach(Slip::OutOfOrder, load).count(count))
            }
            _ => None,
        }
    }

    /// Bags that got into a plane within so many seconds of its first one.
    fn in_time(&self, flight: u8, most: u32) -> usize {
        let Some(first) = self.loads_of(flight).next() else { return 0 };
        self.loads_of(flight).filter(|load| load.at - first.at <= seconds(most)).count()
    }

    /// The bag that brought a flight to so many percent.
    fn reached(&self, flights: &Flights, flight: u8, percent: u32) -> Option<&Load> {
        let needed = share(flights.get(flight).arrivals.len(), percent).max(1);
        self.loads_of(flight).nth(needed - 1)
    }

    /// What only shows when all planes have left.
    pub(super) fn look_back(&self, flights: &Flights) -> Option<Breach> {
        match &self.wish {
            Wish::Teams { bags, percent } => self.loose_team(*bags, *percent),
            Wish::NeckAndNeck { percent, .. } => {
                let empty = |flight: &&u8| self.reached(flights, **flight, *percent).is_none();
                let flight = *self.flights.iter().find(empty)?;
                let last = self.loads_of(flight).next_back()?;
                let close = flights.get(flight).close;
                let loaded = self.loads_of(flight).count() * 100;
                let count = loaded / flights.get(flight).arrivals.len().max(1);
                Some(Breach::new(Slip::NeverFull, last.gate, close).count(count as u32))
            }
            Wish::Together { percent, seconds: most } => {
                let wrong = |flight: &u8| {
                    let in_time = self.in_time(*flight, *most);
                    let is_short = in_time < share(flights.get(*flight).arrivals.len(), *percent);
                    let last = self.loads_of(*flight).next_back().filter(|_| is_short)?;
                    Some(breach(Slip::Scattered, last).count(in_time as u32))
                };
                self.flights.iter().find_map(wrong)
            }
            Wish::LastIn { bag, percent } => {
                let wrong = |flight: &u8| {
                    let mut last = self.last_of(*flight, *percent);
                    last.find(|load| load.kind != *bag).map(|load| breach(Slip::NotLast, load))
                };
                self.flights.iter().filter_map(wrong).min_by_key(Breach::order)
            }
            Wish::Pairs { bags, percent } => {
                let wrong = self.flights.iter().flat_map(|flight| self.out_of_turn(*flight, *bags));
                let wrong: Vec<&Load> = wrong.collect();
                let of = self.pairs(*bags).max(1);
                let count = (wrong.len() * 100).div_ceil(of) as u32;
                let first = wrong.first().filter(|_| wrong.len() * 100 > of * *percent as usize)?;
                Some(breach(Slip::OutOfTurn, first).count(count))
            }
            Wish::Silence { percent, .. } => {
                let (cell, at) = self.house.loudest.map(|(_, cell, at)| (cell, at))?;
                let count = self.house.percent();
                (count > *percent).then(|| Breach::new(Slip::Loud, cell, at).count(count))
            }
            Wish::Thrifty { most } => {
                let (cell, _) = self.drawn.iter().max_by_key(|(cell, drawn)| (*drawn, *cell))?;
                let (count, at) = (self.energy_each(), self.loads.last()?.at);
                (count > *most).then(|| Breach::new(Slip::Hungry, *cell, at).count(count))
            }
            _ => None,
        }
    }

    /// The last so many percent of the bags a flight loaded.
    fn last_of(&self, flight: u8, percent: u32) -> impl Iterator<Item = &Load> {
        let count = self.loads_of(flight).count();
        self.loads_of(flight).skip(count - share(count, percent))
    }

    /// Bags that came right after one of their own kind although one of the other kind was still to
    /// come. When there is nobody left to take turns with, the rest may follow as it is.
    fn out_of_turn(&self, flight: u8, bags: [BagKind; 2]) -> Vec<&Load> {
        let mine = self.loads_of(flight).filter(|load| bags.contains(&load.kind));
        let loads: Vec<&Load> = mine.collect();
        let last = bags.map(|kind| loads.iter().rposition(|load| load.kind == kind).unwrap_or(0));
        let is_wrong = |(index, pair): &(usize, &[&Load])| {
            let other = usize::from(pair[1].kind == bags[0]);
            pair[0].kind == pair[1].kind && last[other] > index + 1
        };
        loads.windows(2).enumerate().filter(is_wrong).map(|(_, pair)| pair[1]).collect()
    }

    fn pairs(&self, bags: [BagKind; 2]) -> usize {
        self.loads.iter().filter(|load| bags.contains(&load.kind)).count()
    }

    /// Power per bag that is in its plane, in the unit of the report.
    fn energy_each(&self) -> u32 {
        let units = 1000 * u64::from(TICKS_PER_SECOND) * self.loads.len().max(1) as u64;
        (self.energy / units) as u32
    }

    /// How far it is: so many of so many, or an amount and its limit.
    pub(super) fn score(&self, flights: &Flights) -> (u32, u32) {
        let bags = |concerned: &dyn Fn(BagKind) -> bool| {
            let all = self.flights.iter().flat_map(|flight| &flights.get(*flight).arrivals);
            all.filter(|arrival| concerned(arrival.kind)).count() as u32
        };
        match &self.wish {
            Wish::NeckAndNeck { percent, .. } => {
                let there = self.flights.iter();
                let there = there.filter(|id| self.reached(flights, **id, *percent).is_some());
                (there.count() as u32, self.flights.len() as u32)
            }
            Wish::Together { seconds: most, .. } => {
                let in_time = self.flights.iter().map(|flight| self.in_time(*flight, *most));
                (in_time.sum::<usize>() as u32, bags(&|_| true))
            }
            Wish::LastIn { bag, percent } => {
                let last = self.flights.iter().flat_map(|flight| self.last_of(*flight, *percent));
                last.fold((0, 0), |(kept, of), load| (kept + u32::from(load.kind == *bag), of + 1))
            }
            Wish::Pairs { bags, .. } => {
                let wrong =
                    self.flights.iter().map(|flight| self.out_of_turn(*flight, *bags).len());
                let of = self.pairs(*bags);
                ((of - wrong.sum::<usize>()) as u32, of as u32)
            }
            Wish::Silence { percent, .. } => (self.house.percent(), *percent),
            Wish::Thrifty { most } => (self.energy_each(), *most),
            Wish::Spread { percent } => (self.busiest(flights), *percent),
            Wish::Trickle { bags } => (self.crowd, *bags),
            Wish::Full { boxes } => (self.crowd, *boxes),
            Wish::Dim { most } => (self.house.peak, *most),
            Wish::Teams { bags: size, .. } => (self.in_teams(*size), bags(&|_| true)),
            Wish::Hush { from, to, .. } => (self.house.still / TICKS_PER_SECOND, to - from),
            Wish::OffLimits { strip } => {
                let of = strip.cells().count() as u32;
                (of - self.house.built.min(of), of)
            }
            wish => (self.kept, bags(&|kind| wish.concerns(kind))),
        }
    }

    /// Percent of its bags on the busiest line.
    fn busiest(&self, flights: &Flights) -> u32 {
        let of: usize = self.flights.iter().map(|id| flights.get(*id).arrivals.len()).sum();
        let most = self.carried.iter().map(|(_, bags)| *bags).max().unwrap_or(0);
        most * 100 / (of as u32).max(1)
    }
}

impl Wishes {
    /// What is wished of the hall itself, looked at every tick. `draw` is the power of this tick,
    /// `hungriest` the place that takes most of it.
    pub(crate) fn watch_house(
        &mut self,
        layout: &Layout,
        now: u32,
        draw: u32,
        hungriest: impl Fn() -> Cell,
    ) {
        for watched in self.iter_mut() {
            let house = &mut watched.house;
            match &watched.wish {
                Wish::Silence { from, to, .. } => {
                    let is_quiet = (seconds(*from)..seconds(*to)).contains(&now);
                    let sum = if is_quiet { &mut house.quiet } else { &mut house.usual };
                    *sum = (sum.0 + u64::from(draw), sum.1 + 1);
                    if is_quiet && draw > house.loudest.map_or(0, |(most, ..)| most) {
                        house.loudest = Some((draw, hungriest(), now));
                    }
                }
                Wish::OffLimits { strip } => {
                    let mut taken = strip.cells().filter(|cell| layout.at(*cell).is_some());
                    let Some(first) = taken.next() else { continue };
                    house.built = house.built.max(1 + taken.count() as u32);
                    watched.slip(Breach::new(Slip::BuiltOver, first, now));
                }
                _ => {}
            }
        }
    }
}

impl House {
    /// What it draws in the quiet time, in percent of what it draws the rest of the day.
    pub(super) fn percent(&self) -> u32 {
        let (inside, ticks) = self.quiet;
        let (outside, rest) = self.usual;
        let quiet = inside * u64::from(rest.max(1)) * 100;
        quiet.div_ceil((outside * u64::from(ticks.max(1))).max(1)).min(u64::from(u32::MAX)) as u32
    }
}
