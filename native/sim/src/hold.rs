//! What a hold bar waits for. It lies across a belt, and everything behind it stands and draws no power.

use serde::{Deserialize, Serialize};

use crate::arrival::Setting;
use crate::grid::Cell;
use crate::part::{Config, PartKind, PartSpec};
use crate::units::seconds;
use crate::world::World;

/// The most bags a bar counts, and the fewest: one alone is no group.
pub const COUNTS: std::ops::RangeInclusive<u32> = 2..=40;
/// How warm a fuse may be for a bar that watches it, in percent of what makes it blow.
pub const WARMTH: std::ops::RangeInclusive<u32> = 10..=90;
/// So long the first bag of a group has stood before the bar goes up: a group is no group without a pause.
pub const PAUSE_TICKS: u32 = seconds(3);
/// A group that does not fill up goes after its first bag has stood this long.
pub const GROUP_TICKS: u32 = seconds(30);
/// A bar may wait for a field on which another one stands that waits for a field. No longer chain
/// than this: nobody could see any more why a belt stands.
pub const LONGEST_CHAIN: usize = 3;

#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Until {
    /// So many bags stand behind it. They go together, then it closes again.
    Bags(u32),
    /// A second of the day. Before it stands shut, after it open.
    Hour(u32),
    /// A plane takes bags at this gate.
    Gate(u8),
    /// No bag is on this field.
    Field(Cell),
    /// The fuse is no warmer than so many percent. It stands shut from there until half of that.
    Fuse(u32),
}

impl Default for Until {
    fn default() -> Self {
        Until::Bags(10)
    }
}

impl PartSpec {
    /// What a hold bar waits for, `None` for one that is always open and for all other parts.
    pub fn until(&self) -> Option<Until> {
        match self.config {
            Config::Hold(until) => Some(until),
            _ => None,
        }
    }

    /// The field a bar is tied to.
    fn tie(&self) -> Option<Cell> {
        match self.until() {
            Some(Until::Field(cell)) => Some(cell),
            _ => None,
        }
    }
}

impl World {
    /// Whether a bar on `cell` may wait for this.
    pub(crate) fn can_wait_for(&self, cell: Cell, until: Until) -> bool {
        match until {
            Until::Bags(count) => COUNTS.contains(&count),
            Until::Fuse(percent) => WARMTH.contains(&percent) && self.knows(Setting::WatchFuse),
            Until::Hour(second) => seconds(second) <= self.content.day_ticks(),
            Until::Gate(stand) => usize::from(stand) < self.content.airport.stands.len(),
            Until::Field(field) => {
                self.layout.index(field).is_some() && self.is_short_chain(cell, field)
            }
        }
    }

    /// Follows the ties from bar to bar. They never come back to the first one.
    fn is_short_chain(&self, cell: Cell, field: Cell) -> bool {
        let mut at = field;
        for _ in 0..LONGEST_CHAIN {
            if at == cell {
                return false;
            }
            let next = self.layout.part_at(at).and_then(|part| part.spec.tie());
            match next {
                Some(next) => at = next,
                None => return true,
            }
        }
        false
    }

    /// Every bar that waits for a field, and that field: the ties on the floor.
    pub fn ties(&self) -> Vec<(Cell, Cell)> {
        let bars = self.layout.iter().filter(|(_, part)| part.spec.kind == PartKind::HoldBar);
        let mut ties: Vec<(Cell, Cell)> =
            bars.filter_map(|(_, part)| Some((part.spec.cell, part.spec.tie()?))).collect();
        ties.sort_unstable();
        ties
    }
}
