//! Belts that wait for each other in a circle: the sign that lets nothing out, else the place where they meet.

use std::cmp::Reverse;

use super::parts::end_of;
use super::{Cause, Spot};
use crate::line::{LineEnd, LineId};
use crate::part::PartKind;
use crate::world::World;

impl World {
    /// A circle is full of bags that nothing takes out of it: the mistake is where they should have left.
    fn fault_in(&self, lines: &[LineId]) -> Option<Spot> {
        let mut found: Vec<(Spot, u32)> = Vec::new();
        for id in lines {
            let Some(spot) = self.network.line(*id).head().and_then(|head| self.fault_of(head.bag))
            else {
                continue;
            };
            match found.iter_mut().find(|(known, _)| *known == spot) {
                Some((_, bags)) => *bags += 1,
                None => found.push((spot, 1)),
            }
        }
        let first = |spot: &Spot| Reverse(spot.cell);
        found.into_iter().max_by_key(|(spot, bags)| (*bags, first(spot))).map(|(spot, _)| spot)
    }

    /// Everybody waits for the next one. The sign belongs where bags of two belts meet and have only
    /// one to go on, else where they cross, and always at the same place.
    pub(super) fn name_circle(&self, lines: &[LineId]) -> Spot {
        if let Some(fault) = self.fault_in(lines) {
            return fault;
        }
        let end = |id: &LineId| end_of(self.network.line(*id));
        let at = |id: &LineId| match self.network.line(*id).end {
            LineEnd::Node(part) => self.layout.part(part).spec.cell,
            _ => end(id),
        };
        let meets = |id: &LineId| match self.network.line(*id).end {
            LineEnd::Node(part) => match self.layout.part(part).spec.kind {
                kind if kind.is_belt() => 0,
                PartKind::Crossing => 1,
                _ => 2,
            },
            _ => 2,
        };
        let cell = lines.iter().map(|id| (meets(id), at(id))).min().map(|(_, cell)| cell);
        Spot::new(Cause::Circle, cell.expect("a circle has belts"))
    }
}
