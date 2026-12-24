//! What is wrong with a part as it stands, whoever uses it.

use std::collections::HashSet;

use super::naming::is_blank;
use super::{Cause, Fault};
use crate::grid::Cell;
use crate::layout::{Layout, Part};
use crate::part::{OUT_FRONT, PartKind, PartSpec, Port};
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

impl World {
    /// Everything that is wrong with the plan, one mistake per cell: what keeps a flight from its
    /// gate, and parts that cannot do their job. Signs over the machine are made of this.
    pub fn faults(&mut self) -> Vec<Fault> {
        self.know();
        let is_over = |fault: &Fault| {
            !fault.flights.is_empty() && fault.flights.iter().all(|id| self.flights.is_late(*id))
        };
        let known = self.known().into_iter().flat_map(|known| &known.faults);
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
            if seen.insert(spec.cell) {
                let (flights, halls) = (Vec::new(), Vec::new());
                let cell = spec.cell;
                faults.push(Fault { cause, cell, flights, halls, gate: None, partial: false });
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
