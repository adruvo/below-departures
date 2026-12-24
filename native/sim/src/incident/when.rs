//! When something happens that happens once: by the day, by what was reached, by what was said.

use serde::{Deserialize, Serialize};

use crate::campaign::Books;

/// All of it has to hold.
#[derive(Clone, Debug, Default, PartialEq, Eq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct When {
    /// From this day on.
    #[serde(default)]
    pub day: u32,
    /// Contracts that were on target once.
    #[serde(default)]
    pub after: Vec<String>,
    #[serde(default)]
    pub flags: Vec<String>,
    /// Not when one of these is set.
    #[serde(default)]
    pub unless: Vec<String>,
}

impl When {
    pub fn holds(&self, books: &Books) -> bool {
        books.day >= self.day
            && self.after.iter().all(|contract| books.has_fulfilled(contract))
            && self.flags.iter().all(|flag| books.flags.contains(flag))
            && !self.unless.iter().any(|flag| books.flags.contains(flag))
    }
}
