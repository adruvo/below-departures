//! Parts that cannot do their job as they stand. The view puts a small sign over them.

use std::collections::HashSet;

use crate::grid::Cell;
use crate::part::PartKind;
use crate::rule::Condition;
use crate::world::World;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
#[repr(u8)]
pub enum Advice {
    /// A diverter or sorter exit without a rule.
    NoRule = 1,
    /// Nothing takes the bags at the side exit.
    NoSideBelt = 2,
    /// Sorter track that does not close to a loop.
    OpenLoop = 3,
    /// Nothing takes the bags in front of a machine or at the end of a belt that carries bags.
    DeadEnd = 4,
}

pub fn advice(world: &World) -> Vec<(Cell, Advice)> {
    let mut found = Vec::new();
    let layout = &world.layout;
    let rings = world.network.rings.iter();
    let on_ring: HashSet<Cell> =
        rings.flat_map(|ring| ring.tiles.iter().map(|tile| tile.cell)).collect();
    for (_, part) in layout.iter() {
        let spec = &part.spec;
        let no_rule = spec.kind.has_rule()
            && spec.rule().is_none_or(|rule| rule.condition == Condition::None);
        let (side, _) = spec.exit_side();
        let needs_side = matches!(
            spec.kind,
            PartKind::Diverter | PartKind::Scanner | PartKind::BigScanner | PartKind::SorterExit
        );
        // Closures, because most parts are belts that run and need none of the answers.
        let has_side = || {
            spec.exits().into_iter().any(|port| port.slot == side && layout.taker(port).is_some())
        };
        let leads_on = || {
            let front = spec.exits().into_iter().find(|port| port.slot == crate::part::OUT_FRONT);
            front.is_none_or(|port| layout.taker(port).is_some())
        };
        let busy = part.lines.iter().any(|id| {
            world.network.get(*id).is_some_and(|line| line.head().is_some() && !line.moving)
        });
        let advice = if spec.kind.is_track() && !on_ring.contains(&spec.cell) {
            Some(Advice::OpenLoop)
        } else if needs_side && !has_side() {
            Some(Advice::NoSideBelt)
        } else if no_rule {
            Some(Advice::NoRule)
        } else if busy && spec.kind != PartKind::Splitter && !leads_on() {
            Some(Advice::DeadEnd)
        } else {
            None
        };
        found.extend(advice.map(|advice| (spec.cell, advice)));
    }
    found
}
