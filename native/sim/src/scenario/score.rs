//! What can be compared with others once the last evening is over.

use serde::{Deserialize, Serialize};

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
    /// The numbers of the scenario, in its order.
    pub fn scores(&self) -> Vec<u32> {
        self.content.play.rules.scores.iter().map(|score| self.score(*score)).collect()
    }

    fn score(&self, score: Score) -> u32 {
        let of_day = |value: fn(&crate::report::Report) -> u32| self.report().map_or(0, value);
        match score {
            Score::Till => self.books.money,
            Score::Bags => of_day(|report| report.delivered),
            Score::Price => {
                let parts = self.layout.iter().filter(|(_, part)| !part.spec.kind.is_fixed());
                parts.map(|(_, part)| self.content.part(part.spec.kind).cost).sum()
            }
            Score::Room => self.tiles(),
            Score::Time => of_day(|report| report.last),
            Score::Energy => of_day(|report| report.energy),
        }
    }
}
