//! When something happens that happens once: by the day, by what was reached, by what was said.

use serde::{Deserialize, Serialize};

use crate::books::Books;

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
    /// Contracts whose wish was fulfilled once.
    #[serde(default)]
    pub pleased: Vec<String>,
    /// Incidents and steps of stories that have happened, here or at an airport before.
    #[serde(default)]
    pub seen: Vec<String>,
    /// This card of the calendar is on the table or was, see [`crate::evening::Calendar`].
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub card: Option<String>,
    /// Only on an evening without news.
    #[serde(default)]
    pub quiet: bool,
    #[serde(default)]
    pub flags: Vec<String>,
    /// Not when one of these is set.
    #[serde(default)]
    pub unless: Vec<String>,
}

impl When {
    pub fn holds(&self, books: &Books) -> bool {
        let memory = &books.memory;
        books.day >= self.day
            && self.after.iter().all(|contract| books.has_fulfilled(contract))
            && self.pleased.iter().all(|contract| books.pleased.contains(contract))
            && self.seen.iter().all(|id| memory.seen.contains(id))
            && self
                .card
                .as_ref()
                .is_none_or(|card| books.diary.as_ref().is_some_and(|diary| diary.has_seen(card)))
            && (!self.quiet || books.diary.as_ref().is_some_and(|diary| diary.is_quiet))
            && self.flags.iter().all(|flag| memory.flags.contains(flag))
            && !self.unless.iter().any(|flag| memory.flags.contains(flag))
    }
}
