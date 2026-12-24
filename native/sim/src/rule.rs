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
    /// Its flight leaves from one of these gates. Follows the board; as long as nobody knows the
    /// gate of a flight, its bags match no gate.
    Gate {
        /// Numbers of stands, each at most once, sorted.
        gates: Vec<u8>,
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
    /// They only leave here while the way ahead stands still. Without a condition everybody does.
    #[serde(default, skip_serializing_if = "std::ops::Not::not")]
    pub full: bool,
}

impl Rule {
    pub fn flights(mut flights: Vec<u8>) -> Self {
        flights.sort_unstable();
        flights.dedup();
        Self { condition: Condition::Flight { flights }, except: false, full: false }
    }

    pub fn gates(mut gates: Vec<u8>) -> Self {
        gates.sort_unstable();
        gates.dedup();
        Self { condition: Condition::Gate { gates }, except: false, full: false }
    }

    pub fn status(status: Status) -> Self {
        Self { condition: Condition::Status { status }, except: false, full: false }
    }

    pub fn kind(kind: BagKind) -> Self {
        Self { condition: Condition::Kind { kind }, except: false, full: false }
    }

    /// The same rule, but only while the way ahead stands still.
    pub fn when_full(self) -> Self {
        Self { full: true, ..self }
    }

    /// Whether it is meant for this bag. A rule that waits for a full way ahead has a second question,
    /// which only the part can answer.
    pub fn matches(&self, bag: &Bag, flights: &Flights) -> bool {
        let hit = match &self.condition {
            Condition::None => return self.full,
            Condition::Kind { kind } => bag.kind == *kind,
            Condition::Status { status } => status_of(*status, bag, flights),
            // An unread bag has no known flight: it neither matches nor counts as an exception.
            _ if !bag.read => return false,
            // A bag that missed its plane has no business at the gate any more.
            Condition::Flight { .. } | Condition::Gate { .. } if flights.is_late(bag.flight) => {
                false
            }
            Condition::Flight { flights } => flights.contains(&bag.flight),
            Condition::Gate { gates } => {
                flights.known_gate(bag.flight).is_some_and(|gate| gates.contains(&gate))
            }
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
