//! The one rule on a diverter: which bags leave the belt here.

use serde::{Deserialize, Serialize};

use crate::bag::{Bag, BagKind, Screening};
use crate::flight::Flights;

/// What a diverter looks at. Everything except `Kind` and `Status` needs a bag that was read.
#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize, Default)]
#[serde(tag = "by", rename_all = "snake_case")]
pub enum Condition {
    /// No rule yet: nothing leaves, the sign above the diverter is blank.
    #[default]
    None,
    Flight {
        /// Ids of flights, each at most once, sorted.
        flights: Vec<u8>,
    },
    Airline {
        airline: String,
    },
    Class {
        class: TravelClass,
    },
    Kind {
        kind: BagKind,
    },
    Status {
        status: Status,
    },
    /// The door of its flight closes in less than this many seconds.
    TimeLeft {
        seconds: u32,
    },
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum TravelClass {
    Priority,
    Standard,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Status {
    /// Not read yet.
    Unread,
    /// Still needs to pass security.
    Unscreened,
    Cleared,
    /// Sent to the second look by a scanner.
    Suspicious,
    /// Its chute is not open yet.
    Early,
    /// Its chute is closed for good.
    Late,
}

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize, Default)]
pub struct Rule {
    #[serde(flatten)]
    pub condition: Condition,
    /// Turns the rule round: everything except the matching bags leaves here.
    #[serde(default)]
    pub except: bool,
}

impl Rule {
    pub fn flights(mut flights: Vec<u8>) -> Self {
        flights.sort_unstable();
        flights.dedup();
        Self { condition: Condition::Flight { flights }, except: false }
    }

    pub fn status(status: Status) -> Self {
        Self { condition: Condition::Status { status }, except: false }
    }

    pub fn kind(kind: BagKind) -> Self {
        Self { condition: Condition::Kind { kind }, except: false }
    }

    pub fn matches(&self, bag: &Bag, flights: &Flights) -> bool {
        let hit = match &self.condition {
            Condition::None => return false,
            Condition::Kind { kind } => bag.kind == *kind,
            Condition::Status { status } => status_of(*status, bag, flights),
            // An unread bag has no known flight: it neither matches nor counts as an exception.
            _ if !bag.read => return false,
            Condition::Flight { flights } => flights.contains(&bag.flight),
            Condition::Airline { airline } => flights.airline(bag.flight) == Some(airline),
            Condition::Class { class } => (*class == TravelClass::Priority) == bag.priority,
            Condition::TimeLeft { seconds } => flights
                .ticks_to_close(bag.flight)
                .is_some_and(|left| left < crate::units::seconds(*seconds)),
        };
        hit != self.except
    }
}

fn status_of(status: Status, bag: &Bag, flights: &Flights) -> bool {
    match status {
        Status::Unread => !bag.read,
        Status::Unscreened => bag.screening == Screening::Unscreened,
        Status::Cleared => bag.screening == Screening::Cleared,
        Status::Suspicious => bag.screening == Screening::Suspicious,
        Status::Early => bag.read && flights.is_early(bag.flight),
        Status::Late => bag.read && flights.is_late(bag.flight),
    }
}
