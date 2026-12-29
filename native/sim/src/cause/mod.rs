//! Why a bag does not get to its plane. There is one answer per bag, out of a closed list, and it
//! is the same one for the sign over a part, the panel, the late view and the report.
//!
//! A [`Fault`] is a mistake in the plan: [`route`] follows the bags of each flight through the
//! machine without moving anything, so it is known before a single bag is lost. [`blame`] looks at
//! belts that stand still and names what holds them up. [`verdict`] puts both together for a bag
//! that is lost.

use serde::{Deserialize, Serialize};

use crate::grid::Cell;

mod advice;
mod blame;
mod circle;
mod map;
mod mend;
mod naming;
mod now;
mod parts;
mod route;
mod state;
mod stay;
mod traffic;
mod trial;
mod verdict;
mod wait;
mod walk;
mod way;

pub use advice::{Advice, Idea, Tried};
pub(crate) use route::Knowledge;
pub use traffic::Traffic;
pub(crate) use trial::Ease;
pub(crate) use verdict::sort;
pub use verdict::{Damage, Gone, Verdict};
pub(crate) use wait::Stop;
pub use wait::{Holdups, Queue, Spot, Wait, Waits};

#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Cause {
    /// No belt takes the bags of a check-in hall.
    HallCut,
    /// The land below the gate is not bought, or its bridge is not built.
    GateClosed,
    /// The way leads over ground that is taped off, or over a machine with a day off.
    Taped,
    /// What keeps the bags stands in the water.
    Soaked,
    /// No belt leads to the gate from where the bags come down.
    GateCut,
    /// The belt turns off or passes by, and the one that goes on to the gate begins beside it.
    TurnedAway,
    /// The same, but the belt ends in one that comes from the side, and should cross it.
    NoCrossing,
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
    /// A belt comes back to a crossing it left before: every bag needs that place twice.
    CrossesItself,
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
    /// The first bag in a rack waits for its gate, and those behind it cannot get past.
    RackMixed,
    /// Bags slide into the plane that stands at their gate before their own is there.
    TooEarly,
    /// Bags stand in front of a gate that is still shut, and block the way for everybody.
    ShutGate,
    /// The motor of a belt is broken.
    Motor,
    /// More ran at once than the building has power for, and everything stood in the dark.
    FuseBlown,
    /// Nothing held the bag up. It came down too late for a way this long.
    LongWay,
    /// It went astray before the player changed the hall. As that stands now, it would get there.
    Mended,
    /// It ended somewhere else, and nobody saw why. The report says no more than that.
    Strayed,
    /// A hold bar was still shut.
    BarShut,
    /// No cart gets across a road for now.
    RoadClosed,
}

impl Cause {
    pub const ALL: [Cause; 41] = [
        Cause::HallCut,
        Cause::GateClosed,
        Cause::Taped,
        Cause::Soaked,
        Cause::GateCut,
        Cause::TurnedAway,
        Cause::NoCrossing,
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
        Cause::CrossesItself,
        Cause::Circle,
        Cause::RingFull,
        Cause::ExitFull,
        Cause::TooSlow,
        Cause::HeldTooLong,
        Cause::RackFull,
        Cause::RackMixed,
        Cause::TooEarly,
        Cause::ShutGate,
        Cause::Motor,
        Cause::FuseBlown,
        Cause::LongWay,
        Cause::Mended,
        Cause::Strayed,
        Cause::BarShut,
        Cause::RoadClosed,
    ];

    /// Seen in the plan, before a single bag comes down.
    pub fn is_plan(self) -> bool {
        self <= Cause::NoSecondLook
    }

    /// The bags were on their way and not in time. What helps then is not seen in the plan: it has to be
    /// tried, see [`World::seek_advice`].
    ///
    /// [`World::seek_advice`]: crate::world::World::seek_advice
    pub const fn is_about_time(self) -> bool {
        matches!(
            self,
            Cause::Circle
                | Cause::RingFull
                | Cause::ExitFull
                | Cause::TooSlow
                | Cause::HeldTooLong
                | Cause::RackFull
                | Cause::RackMixed
                | Cause::TooEarly
                | Cause::ShutGate
                | Cause::LongWay
        )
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
                | Cause::Mended
                | Cause::Strayed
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
    /// Where the bags end up instead, when that is one gate and their plane could stand there.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub other: Option<u8>,
    /// Flights that further signs on their way have to let out as well, and where these are.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub also: Vec<(u8, Cell)>,
    /// Only some bags of the flights take the wrong way: those that came early, or those a scanner
    /// does not trust.
    pub partial: bool,
}
