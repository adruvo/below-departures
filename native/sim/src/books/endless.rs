//! After the goal an airport may stay open for good. The world grows a little after every good day
//! and shrinks after a bad one, so there is always a day that is just too big.

use serde::{Deserialize, Serialize};

use crate::command::CommandError;
use crate::report::Report;
use crate::world::{Time, World};

/// Percent of bags more after a good day, or less after a bad one.
const STEP: u32 = 5;
/// Three times the timetable. No gate takes more bags than that.
pub(crate) const MOST_GROWTH: u32 = 200;
/// Thousandths of bags on time that make a day good, and those that make it bad.
pub const GOOD: u32 = 950;
const BAD: u32 = 900;

#[derive(Clone, Copy, Debug, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct Endless {
    /// The player has decided to go on.
    #[serde(default, rename = "endless")]
    pub is_on: bool,
    /// Percent of bags more than in the timetable.
    #[serde(default)]
    pub growth: u32,
    /// Most bags on time on one good day since then.
    #[serde(default)]
    pub record: u32,
}

impl World {
    pub(crate) fn check_stay(&self) -> Result<(), CommandError> {
        let books = &self.books;
        if self.time != Time::Night || !books.finished {
            Err(CommandError::NotNow)
        } else if books.endless.is_on {
            Err(CommandError::NothingThere)
        } else {
            Ok(())
        }
    }

    /// After a day: remembers the busiest good one and lets the world grow or shrink.
    pub(crate) fn grow(&mut self, report: &Report) {
        let endless = &mut self.books.endless;
        if !endless.is_on {
            return;
        }
        if report.on_time >= GOOD {
            endless.record = endless.record.max(report.delivered);
            endless.growth = (endless.growth + STEP).min(MOST_GROWTH);
        } else if report.on_time < BAD {
            endless.growth = endless.growth.saturating_sub(STEP);
        }
    }
}

/// So many bags instead of `bags` on a day with this growth.
pub(crate) const fn grown(bags: u32, growth: u32) -> u32 {
    bags * (100 + growth) / 100
}
