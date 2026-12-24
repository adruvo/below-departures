//! Belts on which nothing moves on although bags keep coming: what a player has to see at once.

use std::collections::BTreeMap;

use crate::grid::Cell;
use crate::line::{Line, LineId};
use crate::network::targets;
use crate::units::{TILE, seconds};
use crate::world::World;

/// A full belt counts as jammed after this time, and is as bad as it gets after the second one.
const JAM_TICKS: u32 = seconds(4);
const WORST_TICKS: u32 = seconds(10);
/// A belt that moves again forgets this much faster than it learned.
const RELIEF: u32 = 4;
/// Fewer bags are no jam.
pub(crate) const FEW: usize = 5;
/// Belts can run in a circle.
const LONGEST_CHAIN: usize = 64;

/// The place that holds everything behind it up.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Jam {
    pub cell: Cell,
    /// Bags on the full belts that end here.
    pub bags: usize,
}

impl Line {
    /// Called once a tick, after the line moved. Racks are there to be full.
    pub(crate) fn watch(&mut self) {
        let is_full = !self.moving && self.tail() < TILE && self.rack.is_none();
        self.stuck = if is_full {
            (self.stuck + 1).min(WORST_TICKS)
        } else {
            self.stuck.saturating_sub(RELIEF)
        };
    }

    fn is_jammed(&self) -> bool {
        self.stuck >= JAM_TICKS
    }

    /// 0 for a belt that runs, 1 for one that has been full for a long time.
    pub fn jam_share(&self) -> f32 {
        let over = self.stuck.saturating_sub(JAM_TICKS);
        over as f32 / (WORST_TICKS - JAM_TICKS) as f32
    }
}

impl World {
    /// Where queues begin, not every belt that is part of one.
    pub fn jams(&self) -> Vec<Jam> {
        let mut jams: BTreeMap<Cell, usize> = BTreeMap::new();
        for (first, bags) in self.queues_by_front() {
            let first = self.network.line(first);
            *jams.entry(first.lane_at(first.length).cell).or_default() += bags;
        }
        let jams = jams.into_iter().filter(|(_, bags)| *bags >= FEW);
        jams.map(|(cell, bags)| Jam { cell, bags }).collect()
    }

    /// The first line of every queue, with the bags of all lines that stand behind it.
    pub(crate) fn queues_by_front(&self) -> BTreeMap<LineId, usize> {
        let mut queues: BTreeMap<LineId, usize> = BTreeMap::new();
        for (id, line) in self.network.iter().filter(|(_, line)| line.is_jammed()) {
            *queues.entry(self.front_of(id)).or_default() += line.items().len();
        }
        queues
    }

    /// The last full line on the way from `id` on.
    fn front_of(&self, id: LineId) -> LineId {
        let mut at = id;
        for _ in 0..LONGEST_CHAIN {
            let end = self.network.line(at).end;
            let mut ahead = targets(&self.layout, end);
            let Some(next) = ahead.find(|next| self.network.line(*next).is_jammed()) else { break };
            at = next;
        }
        at
    }
}
