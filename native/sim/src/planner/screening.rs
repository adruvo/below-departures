//! Finds what the player has built around a scanner, so that it can be kept and laid again as one piece.

use std::collections::btree_map::Entry;
use std::collections::{BTreeMap, VecDeque};

use crate::layout::Layout;
use crate::part::{PartId, PartKind, PartSpec};

/// Parts from the scanner to the second look, and from there back to the way of the scanner.
const FAR: usize = 16;
/// Parts behind the scanner on which the second look may come back.
const AHEAD: usize = 10;

/// A scanner, the second look its suspicious bags come to, and the way back when there is one. A whole ring goes before
/// one without a way back. Empty when nothing like it stands.
pub fn screening(layout: &Layout) -> Vec<PartSpec> {
    let is_scanner =
        |spec: &PartSpec| matches!(spec.kind, PartKind::Scanner | PartKind::BigScanner);
    let mut open = Vec::new();
    for scanner in layout.sorted_where(is_scanner) {
        let Some((block, is_whole)) = around(layout, scanner) else { continue };
        let specs = block.into_iter().map(|id| layout.part(id).spec.clone()).collect();
        if is_whole {
            return specs;
        }
        if open.is_empty() {
            open = specs;
        }
    }
    open
}

fn around(layout: &Layout, scanner: PartId) -> Option<(Vec<PartId>, bool)> {
    let exits = layout.part(scanner).spec.exits();
    let aside = layout.taker(exits[1])?.0;
    let is_look = |id: PartId| layout.part(id).spec.kind == PartKind::SecondLook;
    let mut block = vec![scanner];
    block.extend(way(layout, aside, is_look)?);
    let look = *block.last()?;

    let ahead = straight_on(layout, scanner);
    let back = layout.taker(layout.part(look).spec.exits()[0]);
    let back =
        back.and_then(|(first, _)| way(layout, first, |id| id == scanner || ahead.contains(&id)));
    let Some(back) = back else { return Some((block, false)) };
    let joins = back.last().and_then(|last| ahead.iter().position(|id| id == last));
    block.extend(ahead.into_iter().take(joins.map_or(0, |at| at + 1)));
    for id in back {
        if !block.contains(&id) {
            block.push(id);
        }
    }
    Some((block, true))
}

/// The parts behind the front of a scanner, one after the other.
fn straight_on(layout: &Layout, scanner: PartId) -> Vec<PartId> {
    let mut parts: Vec<PartId> = Vec::new();
    let mut last = scanner;
    while parts.len() < AHEAD {
        let Some((next, _)) = layout.taker(layout.part(last).spec.exits()[0]) else { break };
        if next == scanner || parts.contains(&next) || !is_way(layout, next) {
            break;
        }
        parts.push(next);
        last = next;
    }
    parts
}

fn is_way(layout: &Layout, id: PartId) -> bool {
    let kind = layout.part(id).spec.kind;
    kind.is_belt() || matches!(kind, PartKind::Crossing | PartKind::Splitter | PartKind::Diverter)
}

/// The shortest way from `first` to a part that is wanted, with both of them.
fn way(layout: &Layout, first: PartId, is_wanted: impl Fn(PartId) -> bool) -> Option<Vec<PartId>> {
    let mut before: BTreeMap<PartId, Option<PartId>> = BTreeMap::from([(first, None)]);
    let mut open = VecDeque::from([(first, 1)]);
    while let Some((id, length)) = open.pop_front() {
        if is_wanted(id) {
            let mut parts = vec![id];
            while let Some(previous) = before[&parts[parts.len() - 1]] {
                parts.push(previous);
            }
            parts.reverse();
            return Some(parts);
        }
        if length == FAR || !is_way(layout, id) {
            continue;
        }
        for exit in layout.part(id).spec.exits() {
            let Some((next, _)) = layout.taker(exit) else { continue };
            if let Entry::Vacant(free) = before.entry(next) {
                free.insert(Some(id));
                open.push_back((next, length + 1));
            }
        }
    }
    None
}
