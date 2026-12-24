//! What an airport remembers for the people who come back.

use std::collections::BTreeSet;

use serde::{Deserialize, Serialize};

use crate::command::CommandError;
use crate::world::{Time, World};

/// Only grows. The next airport of a career begins with what was remembered at those before it, see
/// [`crate::Command::Remember`].
#[derive(Clone, Debug, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct Memory {
    /// What was said and done, see [`crate::incident::Effect::Flag`].
    #[serde(default)]
    pub flags: BTreeSet<String>,
    /// Incidents that happen once and have happened.
    #[serde(default)]
    pub seen: BTreeSet<String>,
}

impl World {
    pub(crate) fn check_memory(&self) -> Result<(), CommandError> {
        let is_first = self.clock == 0 && self.time == Time::Night && self.books.day == 1;
        let is_empty = self.books.memory == Memory::default();
        if is_first && is_empty { Ok(()) } else { Err(CommandError::NotNow) }
    }

    /// The first evening is planned once more, by somebody who has been elsewhere.
    pub(crate) fn remember(&mut self, memory: &Memory) {
        self.books.memory = memory.clone();
        self.prepare_day();
    }
}
