//! Everything a player can do. Commands are validated here and nowhere else.

use serde::{Deserialize, Serialize};

use crate::grid::Cell;
use crate::part::{Config, PartSpec};

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(tag = "do", rename_all = "snake_case")]
pub enum Command {
    /// Takes away the parts on some cells and places others, all or nothing. New parts replace
    /// what is under them.
    Edit {
        #[serde(default)]
        remove: Vec<Cell>,
        #[serde(default)]
        place: Vec<PartSpec>,
    },
    Configure {
        cell: Cell,
        config: Config,
    },
    /// Sends a flight to another stand.
    MoveFlight {
        flight: u8,
        stand: u8,
    },
    SignContract {
        contract: String,
    },
    /// Spends a stamp on one of the offered groups of parts.
    Unlock {
        group: usize,
    },
    BuyParcel {
        parcel: usize,
    },
    OpenDay,
    Undo,
    Redo,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize)]
#[serde(rename_all = "snake_case")]
pub enum CommandError {
    /// Not the player's ground, solid rock or outside.
    NoGround,
    /// A chute or a check-in opening is in the way.
    InTheWay,
    /// Two new parts want the same cell.
    Overlap,
    Locked,
    TooExpensive,
    NothingThere,
    WrongConfig,
    /// Only at night, or only during the day.
    NotNow,
    NotOffered,
    StandTaken,
    /// The gate change on the board is not for the player to decide.
    GateFixed,
    NothingToUndo,
}

impl CommandError {
    pub const fn code(self) -> &'static str {
        match self {
            CommandError::NoGround => "no_ground",
            CommandError::InTheWay => "in_the_way",
            CommandError::Overlap => "overlap",
            CommandError::Locked => "locked",
            CommandError::TooExpensive => "too_expensive",
            CommandError::NothingThere => "nothing_there",
            CommandError::WrongConfig => "wrong_config",
            CommandError::NotNow => "not_now",
            CommandError::NotOffered => "not_offered",
            CommandError::StandTaken => "stand_taken",
            CommandError::GateFixed => "gate_fixed",
            CommandError::NothingToUndo => "nothing_to_undo",
        }
    }
}
