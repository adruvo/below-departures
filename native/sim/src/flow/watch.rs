//! Signs that look at the way ahead: is it full?

use super::Flow;
use crate::event::MotionKind;
use crate::node::{FULL_TICKS, FULLEST_TICKS};
use crate::part::{IN_BACK, OUT_FRONT, PartId, PartKind, Slot};
use crate::ring::TRAY_TICKS;
use crate::units::{LONGEST_BAG, TILE};

/// One tray in so many leaves a full loop at the same sign. The others go on to their own exits.
const TRAYS_BETWEEN: u32 = 5;

impl Flow<'_> {
    /// Diverters look at the belt in front of them once a tick. A queue in front of a slow machine
    /// stands more than it moves, so it counts as well.
    pub(super) fn step_watchers(&mut self) {
        for index in 0..self.network.watchers.len() {
            let id = self.network.watchers[index];
            match self.layout.part(id).spec.kind {
                PartKind::Diverter => {}
                PartKind::HoldBar => {
                    self.step_bar(id);
                    continue;
                }
                _ => continue,
            }
            let first = self.lane(id, IN_BACK).and_then(|line| self.network.line(line).head());
            let length = first.map_or(TILE, |bag| bag.length);
            let stands = self.lane(id, OUT_FRONT).is_some_and(|line| {
                !self.network.line(line).moving && self.room(line, LONGEST_BAG) < length
            });
            self.learn(id, stands, 1);
        }
    }

    /// Whether a bag leaves at a sign that waits for a full way ahead, and whether it may go at all. It
    /// goes straight on as soon as there is room, wherever its sign would send it.
    pub(super) fn give_way(
        &self,
        part: PartId,
        side: Slot,
        wanted: bool,
        length: i32,
    ) -> (bool, bool) {
        let leaves =
            wanted && self.layout.part(part).node.sees_jam() && self.holds(part, side, length);
        (leaves, leaves || self.holds(part, OUT_FRONT, length))
    }

    /// Whether a whole bag gets into the lane even when everything in there stops now. With its end still
    /// on the sign nobody else could give way.
    fn holds(&self, part: PartId, slot: Slot, length: i32) -> bool {
        self.lane(part, slot).is_some_and(|id| {
            let line = self.network.line(id);
            let taken: i32 = line.items().iter().map(|item| item.length).sum();
            line.length - taken >= length || (taken == 0 && line.moving)
        })
    }

    /// Exits look at the trays that come by: a loop is full when there is no empty one for a while.
    pub(super) fn watch_trays(&mut self, ring: usize, tile: usize) {
        let ring = &self.network.rings[ring];
        let part = ring.tiles[tile].part;
        let is_watching = self.layout.part(part).spec.is_watching();
        if is_watching {
            self.learn(part, ring.trays[tile].is_some(), TRAY_TICKS);
        }
    }

    /// A bag left the loop here because that was full.
    pub(super) fn skim(&mut self, part: PartId) {
        let node = &mut self.layout.part_mut(part).node;
        node.wait = FULL_TICKS - TRAYS_BETWEEN * TRAY_TICKS;
        self.note(part, MotionKind::WayClear);
    }

    fn learn(&mut self, part: PartId, stands: bool, ticks: u32) {
        let node = &mut self.layout.part_mut(part).node;
        let before = node.sees_jam();
        node.wait = if stands {
            (node.wait + ticks).min(FULLEST_TICKS)
        } else {
            node.wait.saturating_sub(ticks)
        };
        let now = node.sees_jam();
        if now != before {
            self.note(part, if now { MotionKind::WayFull } else { MotionKind::WayClear });
        }
    }
}
