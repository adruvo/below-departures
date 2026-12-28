//! Hold bars: up or down, once a tick.

use super::{Flow, Verdict};
use crate::event::MotionKind;
use crate::grid::Cell;
use crate::hold::{GROUP_TICKS, PAUSE_TICKS, Until};
use crate::line::NO_LINE;
use crate::part::{IN_BACK, PartId};
use crate::units::{TICKS_PER_SECOND, TILE};

impl Flow<'_> {
    pub(super) fn step_bar(&mut self, id: PartId) {
        let until = self.layout.part(id).spec.until();
        let was_open = self.layout.part(id).node.is_open();
        let is_open = match until {
            None => true,
            Some(Until::Bags(count)) => self.has_group(id, count as usize),
            Some(Until::Hour(second)) => self.flights.now >= second * TICKS_PER_SECOND,
            Some(Until::Gate(stand)) => self.is_needed_now(stand),
            Some(Until::Field(cell)) => self.is_free(cell),
            // Shut it waits until there is room for more than a moment.
            Some(Until::Fuse(percent)) => self.warmth <= percent * if was_open { 10 } else { 5 },
        };
        if is_open != was_open {
            self.layout.part_mut(id).node.turn = u8::from(is_open);
            self.note(id, if is_open { MotionKind::BarUp } else { MotionKind::BarDown });
        }
        // Whoever stands behind a bar stands there on purpose: that is no jam.
        if !is_open && let Some(line) = self.lane(id, IN_BACK) {
            self.network.line_mut(line).stuck = 0;
        }
    }

    /// Counts the bags behind a bar. `away` is how many of a group still have to pass.
    fn has_group(&mut self, id: PartId, count: usize) -> bool {
        let Some(line) = self.lane(id, IN_BACK) else { return false };
        let line = self.network.line(line);
        let (waiting, is_first_there) =
            (line.items().len(), line.head().is_some_and(|head| head.gap == 0));
        let is_full = !line.moving && line.tail() < TILE;
        let node = &mut self.layout.part_mut(id).node;
        if node.away > 0 && waiting > 0 {
            return true;
        }
        node.away = 0;
        node.wait = if is_first_there { node.wait + 1 } else { 0 };
        let is_ready = waiting >= count || is_full;
        if (is_ready && node.wait >= PAUSE_TICKS) || node.wait >= GROUP_TICKS {
            node.away = waiting.min(count) as u32;
            node.wait = 0;
        }
        node.away > 0
    }

    pub(super) fn judge_bar(&mut self, id: PartId) -> Verdict {
        let part = self.layout.part(id);
        let is_group = matches!(part.spec.until(), Some(Until::Bags(_)));
        if !part.node.is_open() || (is_group && part.node.away == 0) {
            return Verdict::Wait;
        }
        let verdict = self.pass_front(id);
        if matches!(verdict, Verdict::Pass(_)) {
            let node = &mut self.layout.part_mut(id).node;
            node.away = node.away.saturating_sub(1);
        }
        verdict
    }

    /// A plane takes bags at the gate, or none will come there any more today.
    fn is_needed_now(&self, stand: u8) -> bool {
        self.flights.open_at(stand).is_some()
            || !self
                .flights
                .active()
                .any(|(_, flight)| flight.stand == stand && flight.close > self.flights.now)
    }

    /// No bag is on a field.
    fn is_free(&self, cell: Cell) -> bool {
        let Some(part) = self.layout.part_at(cell) else { return true };
        let on_tray = self.network.rings.iter().any(|ring| {
            let mut trays = ring.tiles.iter().zip(&ring.trays);
            trays.any(|(tile, tray)| tile.cell == cell && tray.is_some())
        });
        let mut lines = part.lines.iter().filter(|id| **id != NO_LINE);
        let on_belt = lines.any(|id| {
            let line = self.network.line(*id);
            let here = line.lanes.iter().position(|lane| lane.cell == cell);
            here.is_some_and(|index| {
                let start = line.lanes[index].start;
                let end = line.lanes.get(index + 1).map_or(line.length, |next| next.start);
                line.fronts().any(|(item, front)| front > start && front - item.length < end)
            })
        });
        !on_tray && !on_belt
    }
}
