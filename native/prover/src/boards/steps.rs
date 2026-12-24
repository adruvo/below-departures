//! How much work a machine is for a hand: what a player has to do after having thought of it.

use std::collections::BTreeMap;

use sim::grid::{Cell, Dir};
use sim::part::{Config, PartKind, PartSpec};

use super::table::Machine;

/// Drags, clicks and settings that build `machine` where `first` stood. One drag lays a straight piece of
/// one kind of belt with one corner in it, a loop or both ends of a cart.
pub fn steps(machine: &Machine, first: &[PartSpec]) -> usize {
    let new = machine.parts.iter().filter(|part| !first.contains(part));
    let same_place = |part: &PartSpec| {
        first.iter().any(|old| {
            (old.cell, old.kind, old.dir, old.mirror)
                == (part.cell, part.kind, part.dir, part.mirror)
        })
    };
    let (kept, laid): (Vec<&PartSpec>, Vec<&PartSpec>) = new.partition(|part| same_place(part));
    let gone = first.iter().filter(|old| !machine.parts.iter().any(|part| part.cell == old.cell));
    let set = laid.iter().filter(|part| part.config != Config::None).count();
    let is_click = |part: &&&PartSpec| {
        !part.kind.is_belt() && !part.kind.is_track() && part.kind != PartKind::CartEnd
    };
    let clicks = laid.iter().filter(is_click).count();
    let ring = usize::from(laid.iter().any(|part| part.kind.is_track()));
    clicks + set + kept.len() + ring + drags(&laid) + gone.count().min(1) + machine.gates.len()
}

fn drags(laid: &[&PartSpec]) -> usize {
    let belts: BTreeMap<Cell, (PartKind, Dir)> = laid
        .iter()
        .filter(|part| part.kind.is_belt())
        .map(|part| (part.cell, (part.kind, part.dir)))
        .collect();
    let next = |cell: Cell| {
        let (kind, dir) = belts[&cell];
        let to = cell.step(dir);
        belts.get(&to).filter(|(other, _)| *other == kind).map(|_| to)
    };
    let mut left = belts.clone();
    let mut count = 0;
    let has_before = |cell: Cell| belts.keys().any(|other| next(*other) == Some(cell));
    let mut starts: Vec<Cell> = belts.keys().copied().filter(|cell| !has_before(*cell)).collect();
    // What is left then goes round.
    starts.extend(belts.keys());
    for start in starts {
        let Some((_, mut dir)) = left.remove(&start) else { continue };
        let (mut cell, mut corners) = (start, 0);
        while let Some(to) = next(cell).filter(|to| left.contains_key(to)) {
            let (_, turned) = left.remove(&to).expect("just looked");
            corners += usize::from(turned != dir);
            (cell, dir) = (to, turned);
        }
        count += 1 + corners / 2;
    }
    count
}
