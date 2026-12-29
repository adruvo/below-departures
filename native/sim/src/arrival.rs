//! Parts and settings that nobody has to unlock: from a certain evening on they are simply there. The
//! airport file says which and when, see [`crate::content::Airport::arrives`].

use std::collections::BTreeSet;

use serde::{Deserialize, Serialize};

use crate::order::Order;
use crate::part::{Config, PartKind};
use crate::world::World;

/// Something that parts the player has already can be told to do.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Setting {
    /// Rules may wait until the way ahead is full, see [`crate::rule::Rule::full`].
    FullAhead,
    /// Towers may hand out the bags of a flight by kind, see [`crate::order::Order`].
    KeepOrder,
    /// Bars may stand shut while the fuse is warm, see [`crate::hold::Until::Fuse`].
    WatchFuse,
}

impl Setting {
    pub const ALL: [Setting; 3] = [Setting::FullAhead, Setting::KeepOrder, Setting::WatchFuse];
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Serialize, Deserialize)]
#[serde(untagged)]
pub enum Novelty {
    Setting(Setting),
    Part(PartKind),
}

impl World {
    fn has_come(&self, novelty: Novelty) -> bool {
        self.content.airport.arrives.get(&novelty).is_some_and(|day| *day <= self.books.day)
    }

    /// Whether the player may build this part tonight.
    pub fn sells(&self, kind: PartKind) -> bool {
        self.books.parts.contains(&kind) || self.has_come(Novelty::Part(kind))
    }

    /// Every part the player may build tonight.
    pub fn parts_on_sale(&self) -> BTreeSet<PartKind> {
        PartKind::ALL.into_iter().filter(|kind| self.sells(*kind)).collect()
    }

    /// Every setting the player knows tonight.
    pub fn settings(&self) -> Vec<Setting> {
        Setting::ALL.into_iter().filter(|setting| self.knows(*setting)).collect()
    }

    pub fn knows(&self, setting: Setting) -> bool {
        self.has_come(Novelty::Setting(setting))
    }

    /// Whether a part may be told this yet.
    pub(crate) fn knows_config(&self, config: &Config) -> bool {
        match config {
            Config::Rule(rule) => !rule.full || self.knows(Setting::FullAhead),
            Config::Order { order, .. } => {
                *order == Order::AsTheyCame || self.knows(Setting::KeepOrder)
            }
            _ => true,
        }
    }
}
