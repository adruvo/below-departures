//! What of an airport is used tomorrow: its piers, and which of them share bags.

use std::collections::BTreeSet;

use sim::grid::Dir;
use sim::world::World;

/// A pier with everything that is used of it tomorrow.
#[derive(Clone, Default)]
pub(super) struct Pier {
    /// Its number, from the west.
    pub(super) number: usize,
    /// Columns around all its gates, also those that nobody uses.
    pub(super) reach: (i16, i16),
    /// Stand and column, from west to east.
    pub(super) gates: Vec<(u8, i16)>,
    pub(super) halls: Vec<usize>,
    pub(super) hatches: Vec<Hatch>,
}

/// An opening for connecting bags, and whether it lies in the pier.
#[derive(Clone)]
pub(super) struct Hatch {
    pub(super) x: i16,
    pub(super) is_here: bool,
    pub(super) flights: Vec<u8>,
}

impl Pier {
    /// Whether somebody who lands here flies on from the other one.
    pub(super) fn feeds(&self, other: &Pier) -> bool {
        let is_here = |hatch: &Hatch| (self.reach.0..=self.reach.1).contains(&hatch.x);
        other.hatches.iter().any(is_here)
    }
}

/// Piers that get bags from the same halls or from each other, together and one by one. Where the
/// whole airport is one pier it comes in halves.
pub(super) struct Cluster {
    pub(super) whole: Pier,
    pub(super) parts: Vec<Pier>,
}

pub(super) fn clusters(world: &World) -> Vec<Cluster> {
    let airport = &world.content.airport;
    let all: Vec<Vec<u8>> = if airport.piers.is_empty() {
        vec![(0..airport.stands.len() as u8).collect()]
    } else {
        let is_family =
            |pier: &Vec<u8>| pier.iter().all(|stand| airport.stands[usize::from(*stand)].reclaim);
        airport.piers.iter().filter(|pier| !is_family(pier)).cloned().collect()
    };
    let used = |(number, stands): (usize, &Vec<u8>)| {
        pier(world, stands).map(|pier| Pier { number, ..pier })
    };
    let mut groups: Vec<Vec<Pier>> = Vec::new();
    for pier in all.iter().enumerate().filter_map(used) {
        let shares = |other: &Pier| {
            let mut halls = other.halls.iter();
            halls.any(|hall| pier.halls.contains(hall)) || pier.feeds(other) || other.feeds(&pier)
        };
        // It may be what two groups have in common.
        let (friends, others): (Vec<_>, Vec<_>) =
            groups.into_iter().partition(|group| group.iter().any(shares));
        groups = others;
        let mut group: Vec<Pier> = friends.into_iter().flatten().collect();
        group.push(pier);
        group.sort_by_key(|pier| pier.number);
        groups.push(group);
    }
    let join = |mut parts: Vec<Pier>| {
        let stands: Vec<u8> = parts.iter().flat_map(|pier| all[pier.number].clone()).collect();
        let whole = pier(world, &stands).map(|whole| Pier { number: parts[0].number, ..whole });
        if let [one] = &parts[..]
            && airport.piers.is_empty()
        {
            let mut stands = all[one.number].clone();
            stands.sort_by_key(|stand| airport.stands[usize::from(*stand)].cell.x);
            let halves = stands.split_at(stands.len() / 2);
            let halves = [halves.0, halves.1].into_iter().filter_map(|half| pier(world, half));
            parts = halves.collect();
        }
        whole.map(|whole| Cluster { whole, parts })
    };
    groups.into_iter().filter_map(join).collect()
}

fn pier(world: &World, stands: &[u8]) -> Option<Pier> {
    let airport = &world.content.airport;
    let flights: Vec<u8> = world
        .flights
        .active()
        .filter(|(_, flight)| stands.contains(&flight.stand))
        .map(|(id, _)| id)
        .collect();
    let is_late = |id: &u8| world.flights.get(*id).announced > 0;
    let any_gate = flights.iter().any(is_late);
    let is_used = |stand: &u8| {
        let below = airport.stands[usize::from(*stand)].cell.step(Dir::South);
        world.is_stand_built(*stand)
            && world.layout.is_usable(below)
            && (any_gate || flights.iter().any(|id| world.flights.get(*id).stand == *stand))
    };
    let mut gates: Vec<(u8, i16)> = stands
        .iter()
        .filter(|stand| is_used(stand))
        .map(|stand| (*stand, airport.stands[usize::from(*stand)].cell.x))
        .collect();
    gates.sort_by_key(|(_, x)| *x);
    gates.first()?;
    let columns = || stands.iter().map(|stand| airport.stands[usize::from(*stand)].cell.x);
    let (first, last) = (columns().min()?, columns().max()?);
    let sources: BTreeSet<usize> = flights
        .iter()
        .flat_map(|id| &world.flights.get(*id).arrivals)
        .map(|bag| usize::from(bag.source))
        .collect();
    let (hatches, halls): (Vec<usize>, Vec<usize>) =
        sources.into_iter().partition(|source| airport.sources[*source].hatch);
    let hatches = hatches
        .into_iter()
        .map(|source| {
            let x = airport.sources[source].cell.x;
            let comes = |id: &&u8| from(world.flights.get(**id), source).next().is_some();
            Hatch {
                x,
                is_here: (first - 4..=last + 4).contains(&x),
                flights: flights.iter().filter(comes).copied().collect(),
            }
        })
        .collect();
    Some(Pier { number: 0, reach: (first - 1, last + 2), gates, halls, hatches })
}

fn from(flight: &sim::flight::Flight, hall: usize) -> impl Iterator<Item = &sim::flight::Arrival> {
    flight.arrivals.iter().filter(move |bag| usize::from(bag.source) == hall)
}
