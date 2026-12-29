//! Everything a player can do. Commands are validated here and nowhere else.

use serde::{Deserialize, Serialize};

use crate::books::{Gift, Memory};
use crate::grid::Cell;
use crate::incident::Target;
use crate::part::{Config, PartSpec};
use crate::upstairs::Stall;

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
    /// The same where two people ask for one slot: this one gets it.
    SignFor {
        contract: String,
        person: String,
    },
    /// No, thank you. Whoever hears that for the first time asks once more.
    Refuse {
        contract: String,
    },
    /// After a bad day nobody brings news, unless somebody asks for them.
    HearNews,
    /// Somebody gets back what lay on the shelf, see [`crate::keepsake`].
    GiveBack {
        keepsake: String,
    },
    /// Spends a stamp on one of the offered groups of parts.
    Unlock {
        group: usize,
    },
    BuyParcel {
        parcel: usize,
    },
    /// Building works that stay for the whole career.
    Build {
        work: String,
    },
    /// Which of them the money is meant for, nothing for none.
    SaveFor {
        work: Option<String>,
    },
    /// Who stands in the hall tomorrow, by their names in [`crate::incident::Shift`].
    Shift {
        people: Vec<String>,
    },
    /// Colours of the house that were paid before, or 0 for the bare ones.
    Paint {
        livery: u8,
    },
    /// What stands in front of the desks from now on, all of it, see [`crate::upstairs`].
    Upstairs {
        stalls: Vec<Stall>,
    },
    /// After the goal: pays for something that comes along to the next airport.
    Pack {
        gift: Gift,
    },
    /// Before the first morning: what comes along from the last airport.
    Take {
        gift: Gift,
    },
    /// The till is empty: the town pays, and takes a stamp for it.
    AskForHelp,
    /// Gives a stamp back to the town for money, where it has nothing else to buy.
    TradeStamp,
    /// Answers somebody who asks while the airport is open, see [`crate::incident`].
    Decide {
        incident: String,
        choice: String,
        #[serde(flatten)]
        on: Target,
    },
    /// On the first evening of an airport: what has happened at those before it.
    Remember {
        #[serde(flatten)]
        memory: Memory,
    },
    /// After the goal: the airport stays open and the world grows with it.
    StayOpen,
    OpenDay,
    Undo,
    Redo,
}

/// The orders by their name alone, for lists of what is allowed.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum OrderKind {
    Edit,
    Configure,
    MoveFlight,
    SignContract,
    SignFor,
    Refuse,
    HearNews,
    GiveBack,
    Unlock,
    BuyParcel,
    Build,
    SaveFor,
    Shift,
    Paint,
    Upstairs,
    Pack,
    Take,
    AskForHelp,
    TradeStamp,
    Decide,
    Remember,
    StayOpen,
    OpenDay,
    Undo,
    Redo,
}

impl Command {
    pub const fn kind(&self) -> OrderKind {
        match self {
            Command::Edit { .. } => OrderKind::Edit,
            Command::Configure { .. } => OrderKind::Configure,
            Command::MoveFlight { .. } => OrderKind::MoveFlight,
            Command::SignContract { .. } => OrderKind::SignContract,
            Command::SignFor { .. } => OrderKind::SignFor,
            Command::Refuse { .. } => OrderKind::Refuse,
            Command::HearNews => OrderKind::HearNews,
            Command::GiveBack { .. } => OrderKind::GiveBack,
            Command::Unlock { .. } => OrderKind::Unlock,
            Command::BuyParcel { .. } => OrderKind::BuyParcel,
            Command::Build { .. } => OrderKind::Build,
            Command::SaveFor { .. } => OrderKind::SaveFor,
            Command::Shift { .. } => OrderKind::Shift,
            Command::Paint { .. } => OrderKind::Paint,
            Command::Upstairs { .. } => OrderKind::Upstairs,
            Command::Pack { .. } => OrderKind::Pack,
            Command::Take { .. } => OrderKind::Take,
            Command::AskForHelp => OrderKind::AskForHelp,
            Command::TradeStamp => OrderKind::TradeStamp,
            Command::Decide { .. } => OrderKind::Decide,
            Command::Remember { .. } => OrderKind::Remember,
            Command::StayOpen => OrderKind::StayOpen,
            Command::OpenDay => OrderKind::OpenDay,
            Command::Undo => OrderKind::Undo,
            Command::Redo => OrderKind::Redo,
        }
    }
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize)]
#[serde(rename_all = "snake_case")]
pub enum CommandError {
    /// Not the player's ground, or outside.
    NoGround,
    /// A pillar or a wall.
    Pillar,
    /// Behind tape for a day.
    Taped,
    /// Nothing that keeps bags stands in the water.
    Damp,
    /// Machines of this kind do not run today.
    DayOff,
    /// Nothing leaves the part on the side where a belt was to begin.
    NoJoin,
    /// It would tear off an exit that has its rule already.
    CutsExit,
    /// A loop needs two fields each way.
    TooSmall,
    /// Tractors drive here, only a cart gets across.
    Tunnel,
    /// The ceiling is too low for this part here.
    TooLow,
    /// There is no second one of these.
    OnlyOne,
    /// A cart needs two stations on one floor, neither too near nor too far.
    NoPartner,
    /// A chute or a check-in opening is in the way.
    InTheWay,
    /// It would lie across a sorter loop, and the loop would stand still.
    CutsLoop,
    /// Two new parts want the same cell.
    Overlap,
    Locked,
    TooExpensive,
    NothingThere,
    /// The site was given to another building work.
    Chosen,
    WrongConfig,
    /// Only at night, or only during the day.
    NotNow,
    NotOffered,
    /// There is no such order in this scenario.
    NotHere,
    /// This machine is mended with fewer changes.
    EnoughChanged,
    /// No part of this machine may go.
    Stays,
    StandTaken,
    /// Families wait there, or it is a gate and somebody comes home.
    WrongDoor,
    /// The gate change on the board is not for the player to decide.
    GateFixed,
    NothingToUndo,
}

impl CommandError {
    pub const fn code(self) -> &'static str {
        match self {
            CommandError::NoGround => "no_ground",
            CommandError::Pillar => "pillar",
            CommandError::Taped => "taped",
            CommandError::Damp => "damp",
            CommandError::DayOff => "day_off",
            CommandError::NoJoin => "no_join",
            CommandError::CutsExit => "cuts_exit",
            CommandError::TooSmall => "too_small",
            CommandError::Tunnel => "tunnel",
            CommandError::TooLow => "too_low",
            CommandError::OnlyOne => "only_one",
            CommandError::NoPartner => "no_partner",
            CommandError::InTheWay => "in_the_way",
            CommandError::CutsLoop => "cuts_loop",
            CommandError::Overlap => "overlap",
            CommandError::Locked => "locked",
            CommandError::TooExpensive => "too_expensive",
            CommandError::Chosen => "chosen",
            CommandError::NothingThere => "nothing_there",
            CommandError::WrongConfig => "wrong_config",
            CommandError::NotNow => "not_now",
            CommandError::NotOffered => "not_offered",
            CommandError::NotHere => "not_here",
            CommandError::EnoughChanged => "enough_changed",
            CommandError::Stays => "stays",
            CommandError::StandTaken => "stand_taken",
            CommandError::WrongDoor => "wrong_door",
            CommandError::GateFixed => "gate_fixed",
            CommandError::NothingToUndo => "nothing_to_undo",
        }
    }
}
