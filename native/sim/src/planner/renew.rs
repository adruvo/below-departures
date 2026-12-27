//! Better belts where belts lie already: every one keeps its direction, and what stands on the way
//! stays where it is.

use crate::grid::Cell;
use crate::layout::Layout;
use crate::part::{OUT_FRONT, PartId, PartKind, PartSpec, Port};

/// New belts along a drag that only goes over what is joined already, with the bags or against
/// them. `None` when it leads anywhere else.
pub(super) fn retrace(layout: &Layout, kind: PartKind, path: &[Cell]) -> Option<Vec<PartSpec>> {
    let parts: Option<Vec<PartId>> = path.iter().map(|cell| layout.at(*cell)).collect();
    let mut parts = parts?;
    parts.dedup();
    let is_joined =
        |pair: &[PartId]| leads(layout, pair[0], pair[1]) || leads(layout, pair[1], pair[0]);
    if parts.len() < 2 || !parts.windows(2).all(is_joined) {
        return None;
    }
    let belts: Vec<PartSpec> = parts.iter().filter_map(|id| renewed(layout, kind, *id)).collect();
    // From one belt to the machine beside it is a new way, not an old one.
    (belts.len() > 1 || parts.len() > 2).then_some(belts)
}

/// What a click on a belt means: that belt once more, or with a faster one in the hand everything
/// like it before and behind, up to a machine that keeps bags or a belt of another kind.
pub(super) fn stretch(layout: &Layout, kind: PartKind, cell: Cell) -> Option<Vec<PartSpec>> {
    let start = layout.at(cell)?;
    let old = &layout.part(start).spec;
    if !old.kind.is_belt() {
        return None;
    }
    let mut ids = vec![start];
    if speed(kind) > speed(old.kind) {
        let goes_on = |id: PartId| {
            let there = layout.part(id).spec.kind;
            there == old.kind || matches!(there, PartKind::Reader | PartKind::Diverter)
        };
        let ahead = |id: PartId| {
            let port =
                layout.part(id).spec.exits().into_iter().find(|port| port.slot == OUT_FRONT)?;
            layout.taker(port).map(|(next, _)| next)
        };
        let behind = |id: PartId| {
            let entries = layout.part(id).spec.entries().into_iter();
            let feeders = entries.filter_map(|port| layout.feeder(port)).map(|(id, _)| id);
            let feeders: Vec<PartId> = feeders.collect();
            // Where two belts meet nobody knows which of them is meant.
            match feeders.as_slice() {
                [only] if ahead(*only) == Some(id) => Some(*only),
                _ => None,
            }
        };
        follow(&mut ids, start, goes_on, ahead);
        follow(&mut ids, start, goes_on, behind);
    }
    Some(ids.into_iter().filter_map(|id| renewed(layout, kind, id)).collect())
}

fn follow(
    ids: &mut Vec<PartId>,
    start: PartId,
    goes_on: impl Fn(PartId) -> bool,
    step: impl Fn(PartId) -> Option<PartId>,
) {
    let mut at = start;
    while let Some(next) = step(at).filter(|next| goes_on(*next) && !ids.contains(next)) {
        ids.push(next);
        at = next;
    }
}

/// 0 for whatever is no belt.
fn speed(kind: PartKind) -> u8 {
    match kind {
        PartKind::Belt => 1,
        PartKind::FastBelt => 2,
        PartKind::ExpressBelt => 3,
        _ => 0,
    }
}

fn renewed(layout: &Layout, kind: PartKind, id: PartId) -> Option<PartSpec> {
    let spec = &layout.part(id).spec;
    spec.kind.is_belt().then(|| PartSpec::new(kind, spec.cell, spec.dir))
}

fn leads(layout: &Layout, from: PartId, to: PartId) -> bool {
    let takes = |port: Port| layout.taker(port).is_some_and(|(id, _)| id == to);
    layout.part(from).spec.exits().into_iter().any(takes)
}
