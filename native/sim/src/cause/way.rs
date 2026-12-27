//! How long the way to a gate takes when nothing stands on it, and what is slowest on it.

use std::cmp::Reverse;
use std::collections::{BTreeMap, BinaryHeap};
use std::sync::OnceLock;

use super::map::Map;
use super::state::{FAR, Who};
use crate::flight::Arrival;
use crate::flow::keep::trip_ticks;
use crate::grid::Cell;
use crate::line::{Line, LineEnd, LineId, NO_LINE};
use crate::node::{CART_WAIT_TICKS, GOODS_TICKS, LIFT_TICKS, SCAN_TICKS, TOWER_TICKS};
use crate::part::{OUT_FRONT, PartKind};
use crate::ring::TRAY_TICKS;
use crate::units::{SPEED_EXPRESS, SPEED_FAST};
use crate::world::World;

/// The shortest ways of each flight. Worked out when somebody asks for the first time.
#[derive(Clone, Debug, Default)]
pub(crate) struct Ways {
    flights: Vec<OnceLock<Way>>,
}

/// The way of one flight from every belt and loop.
#[derive(Clone, Debug, Default)]
pub(super) struct Way {
    /// Ticks from the start of a place to the gate, [`FAR`] where no way leads there.
    pub(super) ticks: Vec<u32>,
    /// Where to go on, the place itself where the gate is.
    pub(super) next: Vec<usize>,
}

impl Ways {
    pub(super) fn new(flights: usize) -> Self {
        Self { flights: vec![OnceLock::new(); flights] }
    }
}

impl World {
    /// Belts that most of the bags need which come down at a certain time of the day, sorted.
    pub(crate) fn busy_belts(&mut self, from: u32, until: u32) -> Vec<Cell> {
        self.know();
        let mut bags: BTreeMap<LineId, usize> = BTreeMap::new();
        for (id, flight) in self.flights.active() {
            let Some(way) = self.way_of(id) else { continue };
            for source in 0..self.queues.len() {
                let is_meant = |bag: &&Arrival| {
                    usize::from(bag.source) == source && (from..until).contains(&bag.tick)
                };
                let count = flight.arrivals.iter().filter(is_meant).count();
                let mut spot = self.source_line(source);
                if count == 0 || spot == NO_LINE || way.ticks[spot as usize] == FAR {
                    continue;
                }
                while self.network.get(spot).is_some() {
                    *bags.entry(spot).or_default() += count;
                    let next = way.next[spot as usize] as LineId;
                    if next == spot {
                        break;
                    }
                    spot = next;
                }
            }
        }
        let most = bags.values().max().copied().unwrap_or_default();
        let busy = bags.into_iter().filter(|(_, count)| count * 2 >= most);
        let cells = busy.flat_map(|(line, _)| {
            let lanes = self.network.line(line).lanes.iter();
            lanes.map(|lane| self.layout.part(lane.part).spec.clone())
        });
        let mut cells: Vec<Cell> =
            cells.filter(|spec| spec.kind.is_belt()).map(|spec| spec.cell).collect();
        cells.sort_unstable();
        cells.dedup();
        cells
    }

    pub(super) fn way_of(&self, flight: u8) -> Option<&Way> {
        let way = self.known()?.ways.flights.get(usize::from(flight))?;
        Some(way.get_or_init(|| {
            let stand = self.flights.get(flight).stand;
            let who =
                Who { flight, source: 0, stand, kind: None, priority: None, flagged: Some(false) };
            Map::new(self).way_to(who)
        }))
    }

    /// The belt on which bags leave a place to get to their gate, and the ticks from its start.
    fn way_from(&self, cell: Cell, way: &Way) -> Option<(LineId, u32)> {
        let part = self.layout.part_at(cell)?;
        let ways = part.lines.iter().enumerate().filter_map(|(slot, id)| {
            let line = self.network.get(*id)?;
            let all = Some(way.ticks[*id as usize]).filter(|all| *all != FAR)?;
            match line.lanes.iter().find(|lane| lane.cell == part.spec.cell) {
                Some(lane) => Some((*id, all - (lane.start / line.speed) as u32)),
                // Belts behind a machine begin on the next tile.
                None => (slot >= OUT_FRONT).then_some((*id, all)),
            }
        });
        ways.min_by_key(|(id, ticks)| (*ticks, *id))
    }

    /// Ticks from a place to the gate of a flight, `None` when no way leads there.
    pub(super) fn ticks_from(&self, cell: Cell, flight: u8) -> Option<u32> {
        Some(self.way_from(cell, self.way_of(flight)?)?.1)
    }

    /// Where the slowest belts between a place and the gate of a flight begin, if faster ones are
    /// sold.
    pub(super) fn slow_belt_from(&self, cell: Cell, flight: u8) -> Option<Cell> {
        let way = self.way_of(flight)?;
        let mut spot = self.way_from(cell, way)?.0 as usize;
        let mut slowest: Option<(i32, Cell)> = None;
        // A shortest way comes to no place twice.
        for _ in 0..way.next.len() {
            if let Some(line) = self.network.get(spot as LineId)
                && let Some(lane) =
                    line.lanes.iter().find(|lane| self.layout.part(lane.part).spec.kind.is_belt())
                && slowest.is_none_or(|(speed, _)| line.speed < speed)
            {
                slowest = Some((line.speed, lane.cell));
            }
            if way.next[spot] == spot {
                break;
            }
            spot = way.next[spot];
        }
        let sold = [(PartKind::ExpressBelt, SPEED_EXPRESS), (PartKind::FastBelt, SPEED_FAST)];
        let best = sold.iter().find(|(kind, _)| self.books.parts.contains(kind));
        slowest
            .filter(|(speed, _)| best.is_some_and(|(_, best)| speed < best))
            .map(|(_, cell)| cell)
    }
}

impl Map<'_> {
    /// The quickest way from everywhere to a gate, past signs that lead there.
    fn way_to(&self, who: Who) -> Way {
        let gate = self.world.content.airport.stands[usize::from(who.stand)].cell;
        let chute = self.world.layout.at(gate).map(LineEnd::Node);
        let mut ticks = vec![FAR; self.before.len()];
        let mut next: Vec<usize> = (0..self.before.len()).collect();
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
                let mut ways = self.ways(*before).into_iter().filter(|(to, _)| *to == spot);
                if !ways.any(|(to, part)| self.leads(part, who, *before, to)) {
                    continue;
                }
                let there = here + self.ticks_on(*before);
                if there < ticks[*before] {
                    ticks[*before] = there;
                    next[*before] = spot;
                    open.push(Reverse((there, *before)));
                }
            }
        }
        Way { ticks, next }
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
