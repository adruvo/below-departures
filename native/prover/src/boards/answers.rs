//! `content/answers.json`: what our bots found on every board. The game shows them where nobody else has
//! played, and the tests prove with them that a board is worth its place.

use std::collections::BTreeMap;

use serde::{Deserialize, Serialize};
use sim::share::Shared;

use super::search::Found;
use super::table::{Machine, Numbers, Table};

/// By the name of the board, the cheapest machine first.
pub type Answers = BTreeMap<String, Vec<Answer>>;

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Answer {
    pub price: u32,
    pub room: u32,
    pub time: u32,
    pub code: String,
}

impl Answer {
    pub fn of(table: &Table, found: &Found) -> Option<Self> {
        let [price, room, time] = found.outcome.numbers;
        let code = table.with(&found.machine).ok()?.solution().encode();
        Some(Self { price, room, time, code })
    }

    pub fn numbers(&self) -> Numbers {
        [self.price, self.room, self.time]
    }

    /// The machine on its board. `None` when it does not fit there any more.
    pub fn machine(&self, table: &Table) -> Option<Machine> {
        let mut world = table.empty.clone();
        world.lay(Shared::decode(&self.code).ok()?).ok()?;
        Some(super::table::machine_of(&world))
    }
}
