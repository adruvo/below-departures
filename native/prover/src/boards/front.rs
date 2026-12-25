//! Which of many solutions are worth keeping: those nobody beats in all three numbers.

use std::collections::{BTreeMap, BTreeSet};

use sim::grid::Cell;
use sim::part::{PartKind, PartSpec};

use super::search::{Aim, Found};
use super::table::Numbers;

/// As many answers of our bots as the page of a board shows when there is nobody else.
pub const KEPT: usize = 5;

fn beats(one: Numbers, other: Numbers) -> bool {
    one != other && one.iter().zip(other).all(|(one, other)| *one <= other)
}

/// Solutions that no other one beats, the cheapest first.
pub fn front(mut all: Vec<Found>) -> Vec<Found> {
    all.sort_by_key(|found| found.outcome.numbers);
    all.dedup_by_key(|found| found.outcome.numbers);
    let numbers: Vec<Numbers> = all.iter().map(|found| found.outcome.numbers).collect();
    all.retain(|found| !numbers.iter().any(|other| beats(*other, found.outcome.numbers)));
    all
}

/// The best for an aim.
pub fn best(front: &[Found], aim: Aim) -> Option<&Found> {
    front.iter().min_by_key(|found| aim.order(found.outcome.numbers))
}

/// Whether two machines have the same thought: the same gates, the same machines on them, and most of
/// their fields. Of what stood there before, `first`, only the fields count that were changed.
pub fn is_same_idea(one: &Found, other: &Found, first: &[PartSpec]) -> bool {
    let machines = |found: &Found| {
        let mut counts: BTreeMap<PartKind, usize> = BTreeMap::new();
        let parts = found.machine.parts.iter().filter(|part| !part.kind.is_belt());
        parts.for_each(|part| *counts.entry(part.kind).or_default() += 1);
        (counts, found.machine.gates.iter().copied().collect::<BTreeSet<_>>())
    };
    let fields = |found: &Found| -> BTreeSet<Cell> {
        let now = &found.machine.parts;
        let new = now.iter().filter(|part| !first.contains(part));
        let gone = first.iter().filter(|part| !now.contains(part));
        new.chain(gone).flat_map(PartSpec::cells).collect()
    };
    let (mine, theirs) = (fields(one), fields(other));
    let shared = mine.intersection(&theirs).count();
    machines(one) == machines(other) && 3 * shared >= 2 * mine.union(&theirs).count()
}

/// How many different thoughts are among them.
pub fn ideas(front: &[Found], first: &[PartSpec]) -> usize {
    let mut known: Vec<&Found> = Vec::new();
    for found in front {
        if !known.iter().any(|other| is_same_idea(found, other, first)) {
            known.push(found);
        }
    }
    known.len()
}

/// The best of each aim and, as far as there is room, others with thoughts of their own.
pub fn worth_keeping(front: &[Found], first: &[PartSpec]) -> Vec<Found> {
    let mut kept: Vec<&Found> = Aim::ALL.iter().filter_map(|aim| best(front, *aim)).collect();
    for found in front {
        if kept.len() < KEPT && !kept.iter().any(|other| is_same_idea(found, other, first)) {
            kept.push(found);
        }
    }
    front_of(kept)
}

fn front_of(kept: Vec<&Found>) -> Vec<Found> {
    front(kept.into_iter().cloned().collect())
}
