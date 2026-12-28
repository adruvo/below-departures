//! What is known of a bag that is followed through the plan, and what can become of it.

use crate::bag::BagKind;
use crate::cause::Cause;
use crate::grid::Cell;
use crate::layout::Layout;

/// What is known of the bags that are followed. `None` stands for some of each.
#[derive(Clone, Copy, Debug)]
pub(crate) struct Who {
    pub flight: u8,
    pub source: u8,
    pub stand: u8,
    pub kind: Option<BagKind>,
    pub priority: Option<bool>,
    pub flagged: Option<bool>,
}

/// Flight, opening, kind, class, and whether a scanner will not trust it.
pub(super) type Key = (u8, u8, BagKind, bool, bool);

impl Who {
    pub(super) fn key(self) -> Key {
        let is = |known: Option<bool>| known.unwrap_or(false);
        let kind = self.kind.unwrap_or(BagKind::Trolley);
        (self.flight, self.source, kind, is(self.priority), is(self.flagged))
    }
}

/// Time of day, as far as a rule can see it.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord)]
pub(super) enum Phase {
    /// The gate is not on the board yet.
    Unknown,
    Early,
    Open,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(super) enum Screen {
    None,
    Suspicious,
    Cleared,
}

/// A place and everything about a bag that changes on the way.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(super) struct State {
    /// Number of a line, or of a loop behind all lines.
    pub(super) spot: usize,
    pub(super) read: bool,
    pub(super) screen: Screen,
    pub(super) phase: Phase,
}

pub(super) const STATES: usize = 2 * 3 * 3;
/// No belt leads there at all.
pub(super) const FAR: u32 = u32::MAX;
/// A belt that ends so near to a gate was meant for it.
pub(super) const CLOSE: u32 = 3;

impl State {
    pub(super) fn index(self) -> usize {
        self.spot * STATES
            + usize::from(self.read) * 9
            + self.screen as usize * 3
            + self.phase as usize
    }
}

/// Why a machine stands: it is in the water, nobody runs it today, or its motor has given up.
pub(super) fn stopped(layout: &Layout, cell: Cell) -> Cause {
    match cell {
        _ if layout.is_soaked(cell) => Cause::Soaked,
        _ if layout.is_still(cell) => Cause::Taped,
        _ => Cause::Motor,
    }
}

/// How the bags of a state end up when nothing takes them on.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(super) enum End {
    Gate(u8),
    Dead(Cell),
    /// Track that leads nowhere, at its open end.
    OpenRing(Cell),
    /// Nothing moves here today.
    Still(Cause, Cell),
    Found,
    Rides,
}

impl End {
    /// Where the first of them stand because nothing moves there today, with its name.
    pub(super) fn still(lost: &[(State, Option<Self>)]) -> Option<(Cause, Cell)> {
        lost.iter().find_map(|(_, end)| match end {
            Some(Self::Still(cause, cell)) => Some((*cause, *cell)),
            _ => None,
        })
    }
}

/// Whether a rule takes some of the bags, and whether it leaves some.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(super) struct Answer {
    pub(super) yes: bool,
    pub(super) no: bool,
}

impl Answer {
    pub(super) const fn sure(yes: bool) -> Self {
        Self { yes, no: !yes }
    }

    pub(super) fn of(known: Option<bool>) -> Self {
        known.map_or(Self { yes: true, no: true }, Self::sure)
    }
}
