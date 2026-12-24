//! What an airport is played for: a career, the one day everybody has, a visit. Each is an entry in
//! `content/scenarios.json`: which orders there are, how long it goes on, what counts in the end, and
//! what is different about the airport. No rule asks which of them it is, they ask the [`Ruleset`].

mod change;
pub mod daily;
mod judge;
mod score;

use std::collections::{BTreeMap, BTreeSet};

use serde::{Deserialize, Serialize};

use crate::command::{CommandError, OrderKind};
use crate::content::Content;
use crate::rng::Rng;
use crate::world::World;

pub use change::Change;
pub use judge::judge;
pub use score::Score;

/// The usual way to play. Whoever reads an airport gets this one.
pub const CAREER: &str = "career";
pub const GUEST: &str = "guest";
pub const DAILY: &str = "daily";

#[derive(Clone, Debug, Default, PartialEq, Eq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Ruleset {
    /// All others are refused.
    pub orders: BTreeSet<OrderKind>,
    /// After so many days nothing can be ordered any more. Such an airport is the same for everybody:
    /// when an update changes it, it begins again.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub days: Option<u32>,
    /// Whether a part gives its price back while the airport is open. Not where the till decides who is
    /// ahead: nobody sells the machine when the last bag is through.
    pub sells_by_day: bool,
    /// Whether people call and stories go on, see [`crate::incident::When`]. Other trouble takes its turn
    /// everywhere.
    #[serde(default)]
    pub stories: bool,
    /// What is compared with others.
    #[serde(default)]
    pub scores: Vec<Score>,
}

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct Scenario {
    #[serde(flatten)]
    pub rules: Ruleset,
    /// Done to the airport in this order before the first evening.
    #[serde(default)]
    pub changes: Vec<Change>,
}

/// How the airport of a [`Content`] is played.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Play {
    pub scenario: String,
    /// What was left to chance when it was made: the date of a schedule. 0 where nothing was.
    pub deal: u64,
    pub rules: Ruleset,
}

impl Play {
    pub(crate) fn career(scenarios: &BTreeMap<String, Scenario>) -> Option<Self> {
        let rules = scenarios.get(CAREER)?.rules.clone();
        Some(Self { scenario: CAREER.to_owned(), deal: 0, rules })
    }
}

impl Content {
    /// The same airport for another way to play. `None` when nobody has written such a scenario.
    pub fn dealt(&self, scenario: &str, deal: u64) -> Option<Self> {
        let Scenario { rules, changes } = self.scenarios.get(scenario)?.clone();
        let mut content = self.clone();
        let mut rng = Rng::stream(deal, &[9]);
        for change in &changes {
            change.make(&mut content, &mut rng);
        }
        content.calendar = None;
        content.play = Play { scenario: scenario.to_owned(), deal, rules };
        Some(content)
    }

    pub(crate) fn check_scenarios(&self, problems: &mut Vec<String>) {
        for (id, scenario) in &self.scenarios {
            if scenario.rules.days == Some(0) {
                problems.push(format!("scenario {id} is over before it begins"));
            }
            let lists = scenario.changes.iter().filter(|change| !change.is_possible());
            problems.extend(lists.map(|change| format!("scenario {id} cannot do {change:?}")));
        }
        for id in [GUEST, DAILY] {
            if !self.scenarios.contains_key(id) {
                problems.push(format!("scenario {id} is missing"));
            }
        }
    }
}

impl World {
    pub(crate) fn check_rules(&self, order: OrderKind) -> Result<(), CommandError> {
        let rules = &self.content.play.rules;
        if !rules.orders.contains(&order) {
            Err(CommandError::NotHere)
        } else if self.is_played_out() {
            Err(CommandError::NotNow)
        } else {
            Ok(())
        }
    }

    /// Whether the last evening of the scenario is over.
    pub fn is_played_out(&self) -> bool {
        self.content.play.rules.days.is_some_and(|days| self.books.day > days)
    }
}
