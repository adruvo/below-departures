//! How long the way to a gate takes when nothing stands on it, and what is slowest on it.

use std::cmp::Reverse;
use std::collections::BinaryHeap;
use std::sync::OnceLock;

use super::map::Map;
use super::state::{FAR, Who};
use crate::flow::keep::trip_ticks;
use crate::grid::Cell;
use crate::line::{Line, LineEnd, LineId};
use crate::node::{CART_WAIT_TICKS, GOODS_TICKS, LIFT_TICKS, SCAN_TICKS, TOWER_TICKS};
use crate::part::{OUT_FRONT, PartKind};
use crate::ring::TRAY_TICKS;
use crate::world::World;

/// Ticks from the start of each belt and loop to the gate of one flight, [`FAR`] where no way leads
/// there. Worked out when somebody asks for the first time.
#[derive(Clone, Debug, Default)]
pub(crate) struct Ways {
    flights: Vec<OnceLock<Vec<u32>>>,
}

impl Ways {
    pub(super) fn new(flights: usize) -> Self {
        Self { flights: vec![OnceLock::new(); flights] }
    }
}

impl World {
    /// Ticks from a place to the gate of a flight, `None` when no way leads there.
    pub(super) fn ticks_from(&self, cell: Cell, flight: u8) -> Option<u32> {
        let ways = &self.known()?.ways;
        let ticks = ways.flights.get(usize::from(flight))?.get_or_init(|| {
            let stand = self.flights.get(flight).stand;
            let who =
                Who { flight, source: 0, stand, kind: None, priority: None, flagged: Some(false) };
            Map::new(self).ticks_to(who)
        });
        let part = self.layout.part_at(cell)?;
        let ways = part.lines.iter().enumerate().filter_map(|(slot, id)| {
            let line = self.network.get(*id)?;
            let all = Some(ticks[*id as usize]).filter(|all| *all != FAR)?;
            match line.lanes.iter().find(|lane| lane.cell == part.spec.cell) {
                Some(lane) => Some(all - (lane.start / line.speed) as u32),
                // Belts behind a machine begin on the next tile.
                None => (slot >= OUT_FRONT).then_some(all),
            }
        });
        ways.min()
    }
}

impl Map<'_> {
    /// Ticks from the start of every place to a gate, past signs that lead there.
    fn ticks_to(&self, who: Who) -> Vec<u32> {
        let gate = self.world.content.airport.stands[usize::from(who.stand)].cell;
        let chute = self.world.layout.at(gate).map(LineEnd::Node);
        let mut ticks = vec![FAR; self.before.len()];
        let mut open: BinaryHeap<Reverse<(u32, usize)>> = BinaryHeap::new();
        for (id, line) in self.world.network.iter().filter(|(_, line)| Some(line.end) == chute) {
            ticks[id as usize] = length_of(line);
            open.push(Reverse((length_of(line), id as usize)));
        }
        while let Some(Reverse((here, spot))) = open.pop() {
            if ticks[spot] < here {
                continue;
            }
            for before in &self.before[spot] {
                let mut ways = self.ways(*before).into_iter().filter(|(next, _)| *next == spot);
                if !ways.any(|(next, part)| self.leads(part, who, *before, next)) {
                    continue;
                }
                let there = here + self.ticks_on(*before);
                if there < ticks[*before] {
                    ticks[*before] = there;
                    open.push(Reverse((there, *before)));
                }
            }
        }
        ticks
    }

    /// Along a belt and through the machine at its end, or half way round a loop.
    fn ticks_on(&self, spot: usize) -> u32 {
        if spot >= self.lines {
            return self.world.network.rings[spot - self.lines].tiles.len() as u32 * TRAY_TICKS / 2;
        }
        let line = self.world.network.line(spot as LineId);
        let LineEnd::Node(part) = line.end else { return length_of(line) };
        let spec = self.spec(part);
        let inside = match spec.kind {
            PartKind::Scanner => SCAN_TICKS,
            PartKind::Lift => LIFT_TICKS,
            PartKind::GoodsLift => GOODS_TICKS,
            PartKind::Tower => TOWER_TICKS,
            PartKind::CartStart => {
                spec.partner().map_or(0, |to| CART_WAIT_TICKS + trip_ticks(spec.cell, to))
            }
            _ => 0,
        };
        length_of(line) + inside
    }
}

fn length_of(line: &Line) -> u32 {
    (line.length / line.speed) as u32
}
