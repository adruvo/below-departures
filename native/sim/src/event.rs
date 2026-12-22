//! What happened in a tick, for the view, the sounds and the books.

use serde::{Deserialize, Serialize};

use crate::bag::BagKind;
use crate::grid::Cell;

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
}

#[derive(Clone, Debug, PartialEq, Eq, Serialize)]
#[serde(tag = "type", rename_all = "snake_case")]
pub enum Event {
    /// `bag` is the kind, `serial` tells the bags of a kind apart.
    Delivered {
        flight: u8,
        bag: BagKind,
        serial: u32,
        cell: Cell,
        ticks: u32,
    },
    Lost {
        flight: u8,
        reason: Loss,
        cell: Cell,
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
}
