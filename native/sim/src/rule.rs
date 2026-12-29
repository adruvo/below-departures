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
    /// The one with the ribbon.
    Marked,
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

/// All that a rule can ask about a bag, whether it lies on the belt now or came by a while ago.
pub trait Traits {
    fn kind(&self) -> BagKind;
    fn flight(&self) -> u8;
    fn is_read(&self) -> bool;
    fn has_priority(&self) -> bool;
    fn screening(&self) -> Screening;
    fn is_marked(&self) -> bool;

    fn is_early(&self, flights: &Flights) -> bool {
        flights.is_early(self.flight())
    }

    fn is_late(&self, flights: &Flights) -> bool {
        flights.is_late(self.flight())
    }

    fn ticks_to_close(&self, flights: &Flights) -> Option<u32> {
        flights.ticks_to_close(self.flight())
    }
}

impl Traits for Bag {
    fn kind(&self) -> BagKind {
        self.kind
    }

    fn flight(&self) -> u8 {
        self.flight
    }

    fn is_read(&self) -> bool {
        self.read
    }

    fn has_priority(&self) -> bool {
        self.priority
    }

    fn screening(&self) -> Screening {
        self.screening
    }

    fn is_marked(&self) -> bool {
        self.marked
    }
}

impl Rule {
    /// What it asks about, whether it takes those or everybody else.
    pub fn plain(&self) -> Self {
        Self { except: false, ..self.clone() }
    }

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
        self.fits(bag, flights)
    }

    pub fn fits(&self, bag: &impl Traits, flights: &Flights) -> bool {
        let hit = match &self.condition {
            Condition::None => return self.full,
            Condition::Kind { kind } => bag.kind() == *kind,
            Condition::Status { status } => status_of(*status, bag, flights),
            Condition::Marked => bag.is_marked(),
            // An unread bag has no known flight: it neither matches nor counts as an exception.
            _ if !bag.is_read() => return false,
            // A bag that missed its plane has no business at the gate any more.
            Condition::Flight { .. } | Condition::Gate { .. } if bag.is_late(flights) => false,
            Condition::Flight { flights: on_sign } => flights.is_named(bag.flight(), on_sign),
            Condition::Gate { gates } => {
                flights.known_gate(bag.flight()).is_some_and(|gate| gates.contains(&gate))
            }
            Condition::Airline { airline } => flights.airline(bag.flight()) == Some(airline),
            Condition::Class { class } => (*class == TravelClass::Priority) == bag.has_priority(),
            Condition::TimeLeft { seconds } => bag
                .ticks_to_close(flights)
                .is_some_and(|left| left < crate::units::seconds(*seconds)),
        };
        hit != self.except
    }
}

fn status_of(status: Status, bag: &impl Traits, flights: &Flights) -> bool {
    match status {
        Status::Unread => !bag.is_read(),
        Status::Unscreened => bag.screening() == Screening::Unscreened,
        Status::Cleared => bag.screening() == Screening::Cleared,
        Status::Suspicious => bag.screening() == Screening::Suspicious,
        Status::Early => bag.is_read() && bag.is_early(flights),
        Status::Late => bag.is_read() && bag.is_late(flights),
    }
}
