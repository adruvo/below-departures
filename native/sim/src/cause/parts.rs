//! What is wrong with a part as it stands, whoever uses it.

use std::collections::{BTreeSet, HashSet};

use super::map::Map;
use super::state::Who;
use super::walk::Walk;
use super::{Cause, Fault};
use crate::grid::Cell;
use crate::layout::{Layout, Part};
use crate::line::{Line, LineEnd, LineId};
use crate::part::{OUT_FRONT, PartKind, PartSpec, Port};
use crate::rule::{Condition, Rule};
use crate::world::World;

/// Nothing takes the bags at the side exit of a part. Says whether something would on the other
/// side.
pub(super) fn side_fault(layout: &Layout, spec: &PartSpec) -> Cause {
    let (slot, side) = spec.exit_side();
    let ports = spec.exits();
    let other = |port: &Port| Port { side: side.back(), ..*port };
    let port = ports.iter().find(|port| port.slot == slot);
    let is_there = port.is_some_and(|port| layout.taker(other(port)).is_some());
    if is_there { Cause::WrongWay } else { Cause::NoSideBelt }
}

/// Whether a part pushes bags out at its side.
pub const fn has_side_exit(kind: PartKind) -> bool {
    matches!(
        kind,
        PartKind::Diverter | PartKind::Scanner | PartKind::BigScanner | PartKind::SorterExit
    )
}

/// A rule nobody has filled in.
pub(super) fn is_blank(rule: &Rule) -> bool {
    match &rule.condition {
        Condition::None => !rule.full,
        Condition::Flight { flights } => flights.is_empty(),
        Condition::Gate { gates } => gates.is_empty(),
        _ => false,
    }
}

/// A rule about flights, not about what a bag is or how late it is.
pub(super) fn is_personal(rule: &Rule) -> bool {
    !(rule.except || rule.full)
        && matches!(
            rule.condition,
            Condition::Flight { .. } | Condition::Gate { .. } | Condition::Airline { .. }
        )
}

impl Map<'_> {
    /// Stores and towers that these bags get to although nobody has read them.
    pub(super) fn blind_stores(&self, who: Who) -> Vec<Fault> {
        let layout = &self.world.layout;
        if !layout.iter().any(|(_, part)| part.spec.kind.is_store()) {
            return Vec::new();
        }
        let walk = Walk::new(self, who, self.start(who));
        let unread = walk.states.iter().filter(|(state, _)| !state.read && state.spot < self.lines);
        let stores = unread.filter_map(|(state, _)| {
            let line = self.world.network.line(state.spot as LineId);
            let rack = || line.rack.map(|at| line.lane_at(at).part);
            let tower = match line.end {
                LineEnd::Node(part) if self.spec(part).kind == PartKind::Tower => Some(part),
                _ => None,
            };
            rack().or(tower)
        });
        let cells: BTreeSet<Cell> = stores.map(|part| self.spec(part).cell).collect();
        cells
            .into_iter()
            .map(|cell| Fault {
                cause: Cause::NotRead,
                cell,
                flights: vec![who.flight],
                halls: vec![who.source],
                gate: None,
                other: None,
                also: Vec::new(),
                partial: true,
            })
            .collect()
    }
}

impl World {
    /// Everything that is wrong with the plan, one mistake per cell: what keeps a flight from its
    /// gate, and parts that cannot do their job. Signs over the machine are made of this.
    pub fn faults(&mut self) -> Vec<Fault> {
        self.know();
        let is_over = |fault: &Fault| {
            !fault.flights.is_empty() && fault.flights.iter().all(|id| self.flights.is_late(*id))
        };
        let known = self.known().into_iter().flat_map(|known| known.told());
        let mut seen: HashSet<Cell> = HashSet::new();
        // Nobody is helped by a mistake that only bothers planes that are gone.
        let mut faults: Vec<Fault> =
            known.filter(|fault| !is_over(fault) && seen.insert(fault.cell)).cloned().collect();
        let on_ring: HashSet<Cell> = (self.network.rings.iter())
            .flat_map(|ring| ring.tiles.iter().map(|tile| tile.cell))
            .collect();
        for (_, part) in self.layout.iter() {
            let spec = &part.spec;
            let Some(cause) = self.part_fault(part, &on_ring) else { continue };
            let cell = if cause == Cause::DeadEnd { open_end(spec) } else { spec.cell };
            if seen.insert(cell) {
                let (flights, halls) = (Vec::new(), Vec::new());
                faults.push(Fault {
                    cause,
                    cell,
                    flights,
                    halls,
                    gate: None,
                    other: None,
                    also: Vec::new(),
                    partial: false,
                });
            }
        }
        faults
    }

    fn part_fault(&self, part: &Part, on_ring: &HashSet<Cell>) -> Option<Cause> {
        let spec = &part.spec;
        let is_taken = |slot: usize| {
            let mut ports = spec.exits().into_iter().filter(|port| port.slot == slot);
            ports.any(|port| self.layout.taker(port).is_some())
        };
        if spec.kind.is_track() && !on_ring.contains(&spec.cell) {
            // One sign for a piece of track is enough: at its open end.
            let ahead = spec.cell.step(spec.dir);
            let goes_on = self
                .layout
                .part_at(ahead)
                .is_some_and(|next| next.spec.kind.is_track() && next.spec.dir != spec.dir.back());
            return (!goes_on).then_some(Cause::OpenRing);
        }
        if has_side_exit(spec.kind) && !is_taken(spec.exit_side().0) {
            return Some(side_fault(&self.layout, spec));
        }
        if spec.kind.has_rule() && spec.rule().is_none_or(is_blank) {
            return Some(Cause::NoRule);
        }
        // The end of a belt is only wrong once bags stand there.
        let is_busy = part.lines.iter().any(|id| {
            self.network.get(*id).is_some_and(|line| line.head().is_some() && !line.moving)
        });
        let has_front = || spec.exits().iter().any(|port| port.slot == OUT_FRONT);
        let ends =
            is_busy && spec.kind != PartKind::Splitter && has_front() && !is_taken(OUT_FRONT);
        ends.then_some(Cause::DeadEnd)
    }
}

/// Where bags stand that find nothing behind a part: a store is long, and the hole is at its far end.
pub(super) fn open_end(spec: &PartSpec) -> Cell {
    let mut exits = spec.exits().into_iter();
    exits.find(|port| port.slot == OUT_FRONT).map_or(spec.cell, |port| port.cell)
}

/// The same for a line, which may be the inside of a store.
pub(super) fn end_of_line(layout: &Layout, line: &Line) -> Cell {
    let cell = end_of(line);
    layout.part_at(cell).map_or(cell, |part| open_end(&part.spec))
}

/// Where the front bag of a line stands.
pub(super) fn end_of(line: &Line) -> Cell {
    line.lanes[line.lanes.len() - 1].cell
}
