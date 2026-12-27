//! A drag as the player sees it: how far the belt gets, what stops it, whether it joins what it began
//! on, and which old belts it turns.

use crate::command::CommandError;
use crate::grid::{Cell, Dir};
use crate::layout::Layout;
use crate::part::{PartKind, PartSpec};

use super::{lay, renew};

#[derive(Clone, Debug, Default, PartialEq, Eq)]
pub struct Drag {
    pub place: Vec<PartSpec>,
    /// What stands where the belt wanted to go on. It ends in front of it.
    pub stop: Option<CommandError>,
    /// The field that stops it.
    pub stop_at: Option<Cell>,
    /// Why nothing can be built like this.
    pub problem: Option<CommandError>,
    /// Old belts that would lead somewhere else afterwards.
    pub turns: Vec<Cell>,
}

/// Belts along `path`, see [`super::belts`].
pub fn drag(layout: &Layout, kind: PartKind, path: &[Cell], fallback: Dir) -> Drag {
    // Whoever begins on a long machine means its end.
    let start = path.first().and_then(|cell| layout.at(*cell));
    let inside = path.iter().take_while(|cell| start.is_some() && layout.at(**cell) == start);
    let path = &path[inside.count().saturating_sub(1)..];
    let old = match path {
        [cell] => renew::stretch(layout, kind, *cell),
        _ => renew::retrace(layout, kind, path),
    };
    if let Some(place) = old {
        return Drag { place, ..Drag::default() };
    }
    let barriers = path.iter().map(|cell| barrier(layout, *cell));
    let blocked = barriers.enumerate().skip(1).find_map(|(index, why)| Some((index, why?)));
    let (end, stop) = blocked.map_or((path.len(), None), |(index, why)| (index, Some(why)));
    let (place, machine) = lay(layout, kind, &path[..end], fallback);
    let stop_at = machine.or_else(|| path.get(end).copied());
    let stop = if machine.is_some() { Some(CommandError::InTheWay) } else { stop };
    let is_loose = path.len() > 1 && !leads_out(layout, &place, path[0], path[1]);
    let problem = is_loose.then_some(CommandError::NoJoin);
    let turns = place.iter().filter(|spec| spec.cell != path[0]).filter(|spec| {
        let old = layout.part_at(spec.cell).map(|part| &part.spec);
        let is_turned = |old: &PartSpec| old.kind.is_belt() && old.dir != spec.dir;
        spec.kind.is_belt() && old.is_some_and(is_turned)
    });
    let turns = turns.map(|spec| spec.cell).collect();
    Drag { place, stop, stop_at, problem, turns }
}

/// Why no belt can lie here, whatever stands there now.
fn barrier(layout: &Layout, cell: Cell) -> Option<CommandError> {
    if layout.at(cell).is_some() {
        None
    } else if layout.is_tunnel(cell) {
        Some(CommandError::Tunnel)
    } else if layout.is_solid(cell) {
        Some(CommandError::Pillar)
    } else if layout.is_taped(cell) {
        Some(CommandError::Taped)
    } else {
        (!layout.is_usable(cell)).then_some(CommandError::NoGround)
    }
}

/// Whether bags on `from` can go over to `to`, once `place` is built.
fn leads_out(layout: &Layout, place: &[PartSpec], from: Cell, to: Cell) -> bool {
    let new = place.iter().find(|spec| spec.cell == from);
    let spec = new.or_else(|| layout.part_at(from).map(|part| &part.spec));
    spec.is_none_or(|spec| {
        spec.exits().iter().any(|port| port.cell == from && from.step(port.side) == to)
    })
}
