//! Why a bag does not get to its plane. There is one answer per bag, out of a closed list, and it
//! is the same one for the sign over a part, the panel, the late view and the report.
//!
//! A [`Fault`] is a mistake in the plan: [`route`] follows the bags of each flight through the
//! machine without moving anything, so it is known before a single bag is lost. [`blame`] looks at
//! belts that stand still and names what holds them up. [`verdict`] puts both together for a bag
//! that is lost.

use serde::{Deserialize, Serialize};

use crate::grid::Cell;

mod blame;
mod map;
mod naming;
mod parts;
mod route;
mod state;
mod verdict;
mod walk;

pub(crate) use route::Knowledge;
pub(crate) use verdict::sort;
pub use verdict::{Damage, Gone, Verdict};

#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Cause {
    /// No belt takes the bags of a check-in hall.
    HallCut,
    /// The land below the gate is not bought, or its bridge is not built.
    GateClosed,
    /// No belt leads to the gate.
    GateCut,
    /// A belt ends and nothing takes the bags.
    DeadEnd,
    /// Track that does not close to a loop. Its trays stand still.
    OpenRing,
    /// Nothing takes the bags at the side of a machine that pushes them out there.
    NoSideBelt,
    /// The same, but there is a belt on the other side.
    WrongWay,
    /// A diverter or exit without a rule.
    NoRule,
    /// A rule asks for something that is only known of bags that were read.
    NotRead,
    /// The way to the gate begins at an exit whose rule does not name the flight.
    NoExit,
    /// A rule sends the flight away from its gate.
    SentAway,
    /// The bags never pass a scanner.
    NotScreened,
    /// Bags the scanner does not trust never get to the second look.
    NoSecondLook,
    /// A long bag in front of a loop: it does not fit on a tray and holds up everybody else.
    TooLong,
    TooWide,
    Broken,
    Burst,
    Upset,
    /// Somebody opened a sealed pouch.
    Opened,
    /// Bags that missed their plane have no way out and take the room of the others.
    MissedBags,
    /// Belts in a circle, each of them full and waiting for the next one.
    Circle,
    /// Every tray of a loop is taken.
    RingFull,
    /// An exit has no room when its bags come by, so they go round once more.
    ExitFull,
    /// A machine or belt takes fewer bags than come.
    TooSlow,
    /// A rack or tower let the bags go too late for their way to the gate.
    HeldTooLong,
    /// A full rack holds up everything behind it.
    RackFull,
    /// Bags get to their gate before it opens and block the way, or slide into the plane before.
    TooEarly,
    /// The motor of a belt is broken.
    Motor,
    /// More ran at once than the building has power for, and everything stood in the dark.
    FuseBlown,
    /// Nothing held the bag up. It came down too late for a way this long.
    LongWay,
}

impl Cause {
    pub const ALL: [Cause; 30] = [
        Cause::HallCut,
        Cause::GateClosed,
        Cause::GateCut,
        Cause::DeadEnd,
        Cause::OpenRing,
        Cause::NoSideBelt,
        Cause::WrongWay,
        Cause::NoRule,
        Cause::NotRead,
        Cause::NoExit,
        Cause::SentAway,
        Cause::NotScreened,
        Cause::NoSecondLook,
        Cause::TooLong,
        Cause::TooWide,
        Cause::Broken,
        Cause::Burst,
        Cause::Upset,
        Cause::Opened,
        Cause::MissedBags,
        Cause::Circle,
        Cause::RingFull,
        Cause::ExitFull,
        Cause::TooSlow,
        Cause::HeldTooLong,
        Cause::RackFull,
        Cause::TooEarly,
        Cause::Motor,
        Cause::FuseBlown,
        Cause::LongWay,
    ];

    /// Seen in the plan, before a single bag comes down.
    pub fn is_plan(self) -> bool {
        self <= Cause::NoSecondLook
    }

    /// Something is in the way until somebody mends it. The others are only too slow.
    pub const fn is_break(self) -> bool {
        !matches!(
            self,
            Cause::TooSlow
                | Cause::RingFull
                | Cause::ExitFull
                | Cause::HeldTooLong
                | Cause::LongWay
        )
    }
}

/// A mistake in the plan and everybody who suffers from it.
#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct Fault {
    pub cause: Cause,
    pub cell: Cell,
    /// Flights whose bags do not get through, sorted. Empty for a part that nobody needs today.
    pub flights: Vec<u8>,
    /// The openings these bags come from, sorted.
    pub halls: Vec<u8>,
    /// The gate they should have got to, when it is one.
    pub gate: Option<u8>,
    /// Only some bags of the flights take the wrong way: those that came early, or those a scanner
    /// does not trust.
    pub partial: bool,
}

/// A cause at a place, as a bag remembers it.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct Spot {
    pub cause: Cause,
    pub cell: Cell,
}

/// How long a bag stood still because of one thing.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct Wait {
    #[serde(flatten)]
    pub spot: Spot,
    /// Tick of the day it began.
    pub since: u32,
    /// Tick of the day it was last held up.
    pub until: u32,
    pub ticks: u32,
}

/// The time a bag lost on its way: what holds it up now, and what cost it the most so far.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize, Default)]
pub struct Waits {
    now: Option<Wait>,
    /// The longest one because of something that is broken, and the longest one because there is
    /// too much to do. A busy belt is no reason as long as there is a broken one.
    broken: Option<Wait>,
    busy: Option<Wait>,
}

impl Waits {
    pub fn is_none(&self) -> bool {
        self.now.is_none()
    }

    pub(crate) fn add(&mut self, spot: Spot, now: u32, ticks: u32) {
        if let Some(wait) = self.now.as_mut().filter(|wait| wait.spot == spot) {
            wait.ticks += ticks;
            wait.until = now;
        } else {
            self.now = Some(Wait { spot, since: now, until: now, ticks });
        }
        let kind = if spot.cause.is_break() { &mut self.broken } else { &mut self.busy };
        let known = kind.map_or(0, |wait| wait.ticks);
        if self.now.is_some_and(|wait| wait.ticks >= known) {
            *kind = self.now;
        }
    }

    /// Whatever happened before does not matter any more: the bag was waiting anyway.
    pub(crate) fn forget(&mut self) {
        *self = Self::default();
    }

    /// What held the bag up within the last ticks.
    pub(crate) fn latest(&self, now: u32, within: u32) -> Option<Spot> {
        self.now.filter(|wait| wait.until + within >= now).map(|wait| wait.spot)
    }

    /// The wait that made the bag late, if one of them took so long.
    pub fn worst(&self, least: u32) -> Option<Wait> {
        self.broke(least).or(self.was_busy(least))
    }

    /// The longest wait because there was too much to do.
    pub(crate) fn was_busy(&self, least: u32) -> Option<Wait> {
        self.busy.filter(|wait| wait.ticks >= least)
    }

    pub(crate) fn broke(&self, least: u32) -> Option<Wait> {
        self.broken.filter(|wait| wait.ticks >= least)
    }
}
