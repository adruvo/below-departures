//! Things that come to light in an airport and lie on the shelf of its lost and found. Each is found by a deed that
//! somebody has announced, never by chance. What was found is remembered for the whole career.

use std::collections::BTreeMap;

use serde::{Deserialize, Serialize};

use crate::command::CommandError;
use crate::content::Content;
use crate::grid::Area;
use crate::report::Report;
use crate::wish::{Outcome, WishReport};
use crate::world::{Time, World};

/// By name, see `content/keepsakes.json`.
pub type Keepsakes = BTreeMap<String, Keepsake>;

#[derive(Clone, Debug, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Keepsake {
    /// Where it lies.
    pub airport: String,
    /// The card of the calendar with which somebody mentions it.
    pub card: String,
    pub deed: Deed,
    /// The airport at which its owner asks for it.
    #[serde(default)]
    pub owner: Option<String>,
}

/// What a day has to be like.
#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(tag = "do", rename_all = "snake_case", deny_unknown_fields)]
pub enum Deed {
    /// Every bag in its plane on a day on which this contract flies.
    CleanDay {
        contract: String,
    },
    /// The contract is on target.
    Meet {
        contract: String,
    },
    /// Not one bag of this contract is lost.
    LoseNone {
        contract: String,
    },
    /// Its wish is fulfilled.
    Please {
        contract: String,
    },
    Goal,
    /// Something lies on this ground in the evening.
    Lay {
        area: Area,
    },
    /// Nothing stands on the ground that is taped off today.
    ClearTape,
    /// The second look opens so many bags on one day.
    Open {
        bags: u32,
    },
}

/// The flag of something that was found.
pub fn found(id: &str) -> String {
    format!("found_{id}")
}

/// The flag of something that is back with its owner.
pub fn returned(id: &str) -> String {
    format!("returned_{id}")
}

impl Deed {
    fn is_done(&self, world: &World, report: &Report, wishes: &[(String, WishReport)]) -> bool {
        let line = |id: &str| report.contracts.iter().find(|line| line.contract == id);
        let is_covered = |area: &Area| area.cells().any(|cell| world.has_own_part(cell));
        match self {
            Deed::CleanDay { contract } => {
                line(contract).is_some() && report.delivered == report.planned
            }
            Deed::Meet { contract } => line(contract).is_some_and(|line| line.met),
            Deed::LoseNone { contract } => line(contract).is_some_and(|line| line.percent == 100),
            Deed::Please { contract } => {
                let mine = wishes.iter().find(|(id, _)| id == contract);
                mine.is_some_and(|(_, wish)| wish.outcome == Outcome::Kept)
            }
            Deed::Goal => report.goal_reached,
            Deed::Lay { area } => is_covered(area),
            Deed::ClearTape => {
                let tape = &world.content.airport.tape;
                !tape.is_empty() && !tape.iter().any(is_covered)
            }
            Deed::Open { bags } => report.opened >= *bags,
        }
    }

    pub(crate) fn problem(&self, content: &Content) -> Option<&'static str> {
        let (Deed::CleanDay { contract }
        | Deed::Meet { contract }
        | Deed::LoseNone { contract }
        | Deed::Please { contract }) = self
        else {
            return None;
        };
        content.contract(contract).is_none().then_some("a contract that does not exist")
    }
}

impl World {
    /// Whether there is anything but the airport itself on a cell.
    fn has_own_part(&self, cell: crate::grid::Cell) -> bool {
        self.layout.part_at(cell).is_some_and(|part| !part.spec.kind.is_fixed())
    }

    /// Whether somebody has mentioned it here.
    pub fn has_heard_of(&self, keepsake: &Keepsake) -> bool {
        let diary = self.books.diary.as_ref();
        keepsake.airport == self.content.airport.id
            && diary.is_none_or(|diary| diary.has_seen(&keepsake.card))
    }

    /// Things the deeds of this day have brought to light.
    pub(crate) fn find_keepsakes(
        &mut self,
        report: &Report,
        wishes: &[(String, WishReport)],
    ) -> Vec<String> {
        if !self.content.play.rules.stories {
            return Vec::new();
        }
        let content = std::sync::Arc::clone(&self.content);
        let is_new = |id: &str| !self.books.memory.flags.contains(&found(id));
        let new = content.keepsakes.iter().filter(|(id, keepsake)| {
            is_new(id) && self.has_heard_of(keepsake) && keepsake.deed.is_done(self, report, wishes)
        });
        let new: Vec<String> = new.map(|(id, _)| id.clone()).collect();
        self.books.memory.flags.extend(new.iter().map(|id| found(id)));
        new
    }

    /// Whether its owner is here and it can be given back.
    pub fn can_give_back(&self, id: &str) -> bool {
        let flags = &self.books.memory.flags;
        let owner = self.content.keepsakes.get(id).and_then(|keepsake| keepsake.owner.as_ref());
        self.time == Time::Night
            && owner == Some(&self.content.airport.id)
            && flags.contains(&found(id))
            && !flags.contains(&returned(id))
    }

    pub(crate) fn check_give_back(&self, id: &str) -> Result<(), CommandError> {
        if self.can_give_back(id) { Ok(()) } else { Err(CommandError::NotNow) }
    }
}
