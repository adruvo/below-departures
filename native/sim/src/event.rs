//! What happened in a tick, for the view, the sounds and the books.

use serde::{Deserialize, Serialize};

use crate::bag::BagKind;
use crate::cause::Verdict;
use crate::grid::Cell;
use crate::incident::{Effect, End};

/// Why a bag did not reach its plane.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Loss {
    /// Loaded into another plane.
    WrongPlane,
    /// Its door was closed when it got to a chute.
    Late,
    /// Stood at a chute that never loads its flight.
    WrongChute,
    /// Never passed security.
    Unscreened,
    /// Ended in lost and found while its plane could still have taken it.
    GivenUp,
    /// Still below when the airport closed.
    LeftBehind,
    /// A wide bag at the way into an early store.
    TooWide,
    /// A fragile bag dropped.
    Broken,
    /// An animal stood in the cold for too long.
    Upset,
    /// Somebody opened a sealed pouch.
    Incident,
    /// A soft box was pushed once too often.
    Burst,
    /// Missed its plane, got a new tag and left with a later one. That is worth something, see [`Loss::share`].
    Rebooked,
}

impl Loss {
    /// What it costs, as a multiple of the fee for a delivered bag.
    pub const fn weight(self) -> u32 {
        match self {
            // Lost and found sorts it out: the cheapest way to fail.
            Loss::Rebooked => 0,
            Loss::GivenUp => 1,
            Loss::Late | Loss::LeftBehind | Loss::TooWide => 2,
            Loss::WrongChute | Loss::Unscreened => 3,
            Loss::Broken | Loss::Upset | Loss::Burst => 3,
            Loss::WrongPlane => 4,
            // An ambassador calls.
            Loss::Incident => 12,
        }
    }

    /// What is paid all the same, in percent of the fee for a delivered bag.
    pub const fn share(self) -> u32 {
        match self {
            Loss::Rebooked => 50,
            _ => 0,
        }
    }
}

/// How far an effect has come.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize)]
#[serde(rename_all = "snake_case")]
pub enum Stage {
    /// It can still be prevented.
    Soon,
    Begins,
    Ends,
}

#[derive(Clone, Debug, PartialEq, Eq, Serialize)]
#[serde(tag = "type", rename_all = "snake_case")]
pub enum Event {
    /// Too much ran at once. `cell` is where most of the power went.
    FuseBlown {
        cell: Cell,
    },
    PowerBack,
    /// `bag` is the kind, `serial` tells the bags of a kind apart.
    Delivered {
        flight: u8,
        bag: BagKind,
        serial: u32,
        cell: Cell,
        ticks: u32,
    },
    /// The second look opens a bag.
    Opened {
        cell: Cell,
    },
    /// The bag with the ribbon has left the hall.
    Marked {
        flight: u8,
        end: End,
        cell: Cell,
    },
    Lost {
        flight: u8,
        reason: Loss,
        /// Where the bag ended. The mistake may be somewhere else.
        cell: Cell,
        why: Verdict,
    },
    /// Something spoiled a bag that travels on.
    Harmed {
        flight: u8,
        reason: Loss,
        cell: Cell,
    },
    /// The first bag of the day of a kind that needs care comes down.
    SpecialBag {
        bag: BagKind,
        cell: Cell,
    },
    /// The tower has decided where the flight leaves from.
    GateCalled {
        flight: u8,
        stand: u8,
    },
    PlaneArrived {
        flight: u8,
        stand: u8,
    },
    ChuteOpened {
        flight: u8,
        stand: u8,
    },
    ChuteClosed {
        flight: u8,
        stand: u8,
        loaded: u32,
        planned: u32,
    },
    PlaneLeft {
        flight: u8,
        stand: u8,
    },
    DayStarted {
        day: u32,
    },
    DayEnded {
        day: u32,
    },
    Incident {
        incident: String,
        effect: Effect,
        stage: Stage,
        cell: Cell,
    },
    /// Somebody would like an answer.
    Rings {
        incident: String,
    },
    /// `choice` is [`crate::incident::SILENCE`] when nobody gave one.
    Answered {
        incident: String,
        choice: String,
    },
    ContractSigned {
        contract: String,
    },
    GoalReached {
        day: u32,
    },
}

/// Small movements that only matter to eyes and ears.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Motion {
    pub cell: Cell,
    pub what: MotionKind,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
#[repr(u8)]
pub enum MotionKind {
    CheckedIn,
    Read,
    /// A diverter or sorter exit pushed a bag to the side.
    Pushed,
    Passed,
    ScanStarted,
    ScanCleared,
    ScanAlarm,
    SecondLook,
    Opened,
    Stored,
    Released,
    Loaded,
    /// Something dropped, tore or cried out.
    Harmed,
    /// A lift starts with a bag.
    Lifted,
    CartLeft,
    CartArrived,
    /// A sign that waits for it sees the way ahead stand still, and move again.
    WayFull,
    WayClear,
    /// A hold bar lets bags through, and stops them again.
    BarUp,
    BarDown,
    /// A reader gave a late bag the tag of a later plane.
    Rebooked,
    /// A wrapper turns around a bag, and lets it go in foil.
    Wrapping,
    Wrapped,
    /// A box closes, and comes out.
    BoxClosing,
    BoxOut,
}
