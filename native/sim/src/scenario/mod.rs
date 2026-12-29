//! What an airport is played for: a career, the one day everybody has, a visit. Each is an entry in
//! `content/scenarios.json`: which orders there are, how long it goes on, what counts in the end, and
//! what is different about the airport. No rule asks which of them it is, they ask the [`Ruleset`].

mod change;
pub mod daily;
mod judge;
mod score;
mod solution;

use std::collections::{BTreeMap, BTreeSet};

use serde::{Deserialize, Serialize};

use crate::command::{CommandError, OrderKind};
use crate::content::Content;
use crate::grid::Cell;
use crate::part::PartSpec;
use crate::rng::Rng;
use crate::world::{Time, World};

pub use change::Change;
pub use judge::judge;
pub use score::Score;

/// The usual way to play. Whoever reads an airport gets this one.
pub const CAREER: &str = "career";
pub const GUEST: &str = "guest";
pub const DAILY: &str = "daily";
/// Of the Model Room. Not in the list, every board brings its own: see [`crate::content::board`].
pub const BOARD: &str = "board";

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
    /// Who misses the goal, or what somebody wished, has no scores at all.
    #[serde(default, skip_serializing_if = "is_not")]
    pub must_win: bool,
    /// Nothing is built or moved while the airport is open, so a machine is all there is to a plan.
    #[serde(default, skip_serializing_if = "is_not")]
    pub builds_at_night: bool,
    /// In a wish about shared belts the one behind the first reader counts as well: a puzzle for arms right behind it.
    #[serde(default, skip_serializing_if = "is_not")]
    pub counts_first_belt: bool,
    /// The day is over as soon as the last bag is in its plane.
    #[serde(default, skip_serializing_if = "is_not")]
    pub ends_with_last_bag: bool,
    /// So many fields may differ from the machine that stood there. A part that moves changes two.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub most_changes: Option<u32>,
    /// Every part that stood there stays where it is.
    #[serde(default, skip_serializing_if = "is_not")]
    pub keeps_machine: bool,
    /// Nobody says what is wrong with the machine unless they are asked. For the screens.
    #[serde(default, skip_serializing_if = "is_not")]
    pub is_silent: bool,
}

/// What is not special about a scenario is not written down, so its airport keeps its number.
fn is_not(flag: &bool) -> bool {
    !flag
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
        let is_too_late =
            rules.builds_at_night && self.time == Time::Day && order != OrderKind::OpenDay;
        if !rules.orders.contains(&order) {
            Err(CommandError::NotHere)
        } else if self.is_played_out() || is_too_late {
            Err(CommandError::NotNow)
        } else {
            Ok(())
        }
    }

    /// Whether a machine stood here that is not to become just any other.
    pub(crate) fn is_repair(&self) -> bool {
        let rules = &self.content.play.rules;
        rules.keeps_machine || rules.most_changes.is_some()
    }

    /// Whether the machine that stood here may become another one like that. `now` is every part of the
    /// player by the field where it begins.
    pub(crate) fn check_repair(&self, now: &BTreeMap<Cell, &PartSpec>) -> Result<(), CommandError> {
        let rules = &self.content.play.rules;
        let then = &self.content.airport.built;
        let stays = |old: &&PartSpec| {
            now.get(&old.cell).is_some_and(|new| {
                (new.kind, new.dir, new.mirror) == (old.kind, old.dir, old.mirror)
            })
        };
        if rules.keeps_machine && !then.iter().all(|old| stays(&old)) {
            return Err(CommandError::Stays);
        }
        let Some(most) = rules.most_changes else { return Ok(()) };
        if self.changes_from(now) > most { Err(CommandError::EnoughChanged) } else { Ok(()) }
    }

    fn changes_from(&self, now: &BTreeMap<Cell, &PartSpec>) -> u32 {
        let then = self.content.airport.built.iter().map(|old| (old.cell, old));
        let then: BTreeMap<Cell, &PartSpec> = then.collect();
        let fields: BTreeSet<&Cell> = then.keys().chain(now.keys()).collect();
        fields.into_iter().filter(|cell| then.get(cell) != now.get(cell)).count() as u32
    }

    /// The parts of the player by the field where they begin.
    pub(crate) fn machine(&self) -> BTreeMap<Cell, &PartSpec> {
        let parts = self.layout.iter().map(|(_, part)| &part.spec);
        parts.filter(|spec| !spec.kind.is_fixed()).map(|spec| (spec.cell, spec)).collect()
    }

    /// Fields that differ from the machine that stood here on the first evening.
    pub fn changes(&self) -> u32 {
        self.changes_from(&self.machine())
    }

    /// Whether the last evening of the scenario is over.
    pub fn is_played_out(&self) -> bool {
        self.content.play.rules.days.is_some_and(|days| self.books.day > days)
    }
}
