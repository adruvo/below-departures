//! What can be compared with others once the last evening is over.

use serde::{Deserialize, Serialize};

use crate::report::{ContractReport, Report};
use crate::wish::Outcome;
use crate::world::World;

#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Score {
    /// Money in the evening.
    Till,
    /// Bags that caught their plane.
    Bags,
    /// What the parts cost together. Less is better, as in all that follow.
    Price,
    /// Fields under the machine.
    Room,
    /// Ticks from the morning until the last bag was in its plane.
    Time,
    /// Energy for each bag.
    Energy,
}

impl World {
    /// The numbers of the scenario, in its order. `None` when it asks for the goal and that was missed, or
    /// a wish was: where nobody pays, there is no other reason to fulfil one.
    pub fn scores(&self) -> Option<Vec<u32>> {
        let rules = &self.content.play.rules;
        let is_kept =
            |line: &ContractReport| line.wish.is_none_or(|wish| wish.outcome == Outcome::Kept);
        let is_done = |report: &Report| report.goal_reached && report.contracts.iter().all(is_kept);
        let is_won = !rules.must_win || self.report().is_some_and(is_done);
        is_won.then(|| rules.scores.iter().map(|score| self.score(*score)).collect())
    }

    /// What the parts of the machine cost together, and the fields under them.
    pub fn machine_size(&self) -> (u32, u32) {
        let parts = self.layout.iter().filter(|(_, part)| !part.spec.kind.is_fixed());
        (parts.map(|(_, part)| self.content.part(part.spec.kind).cost).sum(), self.tiles())
    }

    fn score(&self, score: Score) -> u32 {
        let of_day = |value: fn(&Report) -> u32| self.report().map_or(0, value);
        match score {
            Score::Till => self.books.money,
            Score::Bags => of_day(|report| report.delivered),
            Score::Price => self.machine_size().0,
            Score::Room => self.machine_size().1,
            Score::Time => of_day(|report| report.last),
            Score::Energy => of_day(|report| report.energy),
        }
    }
}
