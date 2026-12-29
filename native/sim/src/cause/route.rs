//! Follows the bags of a flight through the plan: from their opening, past every rule, to the gate.
//!
//! Lines are the places a bag can be, and loops. What a part does with a bag depends on whether it
//! was read, on what a scanner said and on the time of day, so a place is looked at once for each of
//! these. A bag is safe where the gate can still be reached. The first step from a safe place to one
//! that is not is the mistake.

use std::collections::{BTreeSet, HashMap};

use super::Fault;
use super::map::Map;
use super::state::{Key, Who};
use super::way::Ways;
use crate::bag::{Bag, BagKind, Nature};
use crate::world::{Time, World};

/// Everything the plan does wrong today.
#[derive(Clone, Debug, Default)]
pub(crate) struct Knowledge {
    pub faults: Vec<Fault>,
    /// For flights of which only some bags go astray: the way of each kind of bag.
    singles: HashMap<Key, Option<Fault>>,
    /// Signs that name a flight and lead nowhere, although it gets to its gate another way.
    spares: Vec<Fault>,
    /// Stores that bags get to unread. They let such a bag pass, whatever the time.
    blind: Vec<Fault>,
    pub(super) ways: Ways,
}

impl Knowledge {
    pub(crate) fn of(&self, flight: u8, source: u8) -> Option<&Fault> {
        let mine =
            |fault: &&Fault| fault.flights.contains(&flight) && fault.halls.contains(&source);
        self.faults.iter().filter(mine).min_by_key(|fault| fault.partial)
    }

    /// A mistake that bags of the same flight run into, or a second way of theirs that is broken.
    pub(crate) fn beside(&self, bag: &Bag) -> Option<&Fault> {
        let mine = |fault: &&Fault| {
            fault.flights.contains(&bag.flight) && fault.halls.contains(&bag.source)
        };
        self.of(bag.flight, bag.source).or_else(|| self.spares.iter().find(mine))
    }

    /// The store that could have kept bags of a flight, and does not because nobody read them.
    pub(crate) fn blind_store(&self, flight: u8, source: Option<u8>) -> Option<&Fault> {
        let is_from = |fault: &Fault| source.is_none_or(|source| fault.halls.contains(&source));
        self.blind.iter().find(|fault| fault.flights.contains(&flight) && is_from(fault))
    }

    /// Everything wrong with the plan that a sign can point at.
    pub(super) fn told(&self) -> impl Iterator<Item = &Fault> {
        self.faults.iter().chain(&self.blind)
    }

    /// The same, or a mistake that other bags of its hall run into.
    pub(crate) fn near(&self, bag: &Bag) -> Option<&Fault> {
        let hall = || self.faults.iter().find(|fault| fault.halls.contains(&bag.source));
        self.beside(bag).or_else(hall)
    }

    /// The mistake this very bag runs into.
    pub(crate) fn of_bag(&self, bag: &Bag) -> Option<&Fault> {
        self.of_key((bag.flight, bag.source, bag.kind, bag.priority, bag.flagged))
    }

    fn of_key(&self, key: Key) -> Option<&Fault> {
        let fault = self.of(key.0, key.1)?;
        if fault.partial { self.singles.get(&key)?.as_ref() } else { Some(fault) }
    }
}

impl World {
    /// Follows every flight of the day. Most of the work is done once per call, so ask for all of
    /// them at a time.
    pub(crate) fn follow_all(&self) -> Knowledge {
        let map = Map::new(self);
        let mut faults: Vec<Fault> = Vec::new();
        let mut singles = HashMap::new();
        let mut spares = Vec::new();
        let mut blind = Vec::new();
        for (id, flight) in self.flights.active() {
            let sources: BTreeSet<u8> = flight.arrivals.iter().map(|bag| bag.source).collect();
            for (source, stand) in
                sources.iter().flat_map(|s| self.gates_of(id).into_iter().map(|g| (*s, g)))
            {
                let who =
                    Who { flight: id, source, stand, kind: None, priority: None, flagged: None };
                map.blind_stores(who).into_iter().for_each(|fault| merge(&mut blind, fault));
                // Followed all together some of them may seem lost that are not: a sealed pouch goes
                // past the scanner and boards all the same. Each kind on its own tells.
                let found = map.follow(who).map(|fault| {
                    let kinds: Vec<(Key, Option<Fault>)> =
                        self.kinds_of(who).map(|who| (who.key(), map.follow(who))).collect();
                    (fault, kinds)
                });
                let Some((mut fault, kinds)) =
                    found.filter(|(_, kinds)| kinds.iter().any(|(_, fault)| fault.is_some()))
                else {
                    map.spares(who).into_iter().for_each(|fault| merge(&mut spares, fault));
                    continue;
                };
                fault.partial |= kinds.iter().any(|(_, fault)| fault.is_none());
                singles.extend(kinds);
                merge(&mut faults, fault);
            }
        }
        faults.sort_by_key(|fault| (fault.partial, fault.cause, fault.cell));
        blind.sort_by_key(|fault| fault.cell);
        Knowledge { faults, singles, spares, blind, ways: Ways::new(self.flights.list.len()) }
    }

    /// So many bags of the day run into a mistake, and so many of its flights are pouches that nobody may
    /// open.
    pub fn bags_of(&mut self, fault: &Fault) -> (u32, u32) {
        self.know();
        let (mut lost, mut sealed) = (0, 0);
        for id in &fault.flights {
            for bag in &self.flights.get(*id).arrivals {
                let key = (*id, bag.source, bag.kind, bag.priority, bag.flagged);
                let theirs = self.known().and_then(|known| known.of_key(key));
                let is_it = |one: &Fault| (one.cause, one.cell) == (fault.cause, fault.cell);
                lost += u32::from(theirs.is_some_and(is_it));
                sealed += u32::from(self.content.bag(bag.kind).nature == Nature::Sealed);
            }
        }
        (lost, sealed)
    }

    /// Every kind of bag that comes from there, one after the other.
    fn kinds_of(&self, who: Who) -> impl Iterator<Item = Who> + use<> {
        let arrivals = self.flights.get(who.flight).arrivals.iter();
        let here = arrivals.filter(move |bag| bag.source == who.source);
        let kinds: BTreeSet<(BagKind, bool, bool)> =
            here.map(|bag| (bag.kind, bag.priority, bag.flagged)).collect();
        kinds.into_iter().map(move |(kind, priority, flagged)| Who {
            kind: Some(kind),
            priority: Some(priority),
            flagged: Some(flagged),
            ..who
        })
    }

    /// Where a flight may leave from. Before a late call every gate of the pier has to be ready.
    fn gates_of(&self, id: u8) -> Vec<u8> {
        let flight = self.flights.get(id);
        let is_open = self.time == Time::Night || self.flights.known_gate(id).is_none();
        if flight.announced == 0 || !is_open {
            return vec![flight.stand];
        }
        let is_fit = |stand: &u8| self.is_reachable(*stand) && self.flights.fits(id, *stand);
        let gates: Vec<u8> =
            self.content.pier_of(flight.stand).into_iter().filter(is_fit).collect();
        if gates.is_empty() { vec![flight.stand] } else { gates }
    }
}

fn merge(faults: &mut Vec<Fault>, fault: Fault) {
    let same = |other: &&mut Fault| {
        (other.cause, other.cell, other.partial) == (fault.cause, fault.cell, fault.partial)
    };
    let Some(known) = faults.iter_mut().find(same) else {
        faults.push(fault);
        return;
    };
    known.also.extend(fault.also);
    known.also.sort_unstable();
    known.also.dedup();
    let join = |all: &mut Vec<u8>, more: Vec<u8>| {
        all.extend(more);
        all.sort_unstable();
        all.dedup();
    };
    join(&mut known.flights, fault.flights);
    join(&mut known.halls, fault.halls);
    known.gate = known.gate.filter(|gate| Some(*gate) == fault.gate);
    known.other = known.other.filter(|gate| Some(*gate) == fault.other);
}
