//! The order of a tower: which bag of a flight its crane fetches next.

use serde::{Deserialize, Serialize};

use crate::bag::BagKind;
use crate::part::{Config, PartSpec};

/// In what order the crane of a tower hands out the bags of one flight. The flight whose door closes first
/// goes first in any case.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Default, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Order {
    #[default]
    AsTheyCame,
    /// All of this kind before the others.
    First(BagKind),
    /// All others before this kind.
    Last(BagKind),
}

impl Order {
    /// Whether a bag of this kind lets the others go ahead.
    pub fn puts_back(self, kind: BagKind) -> bool {
        match self {
            Order::AsTheyCame => false,
            Order::First(first) => kind != first,
            Order::Last(last) => kind == last,
        }
    }
}

impl PartSpec {
    pub fn has_order(&self) -> bool {
        self.order() != Order::AsTheyCame
    }

    /// Which bag of a flight a tower hands out next.
    pub fn order(&self) -> Order {
        match self.config {
            Config::Order { order, .. } => order,
            _ => Order::AsTheyCame,
        }
    }
}
