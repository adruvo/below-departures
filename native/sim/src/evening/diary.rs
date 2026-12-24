//! What comes tonight. A career keeps a diary: which cards were played, who has signed, who was refused,
//! and how each day went. From that and the hand of the airport follows everything else.

use std::collections::BTreeSet;

use serde::{Deserialize, Serialize};

use crate::evening::deal::{Dealt, ROOM};
use crate::evening::{Calendar, Person};

/// Below so many percent of all bags nobody wants to hear news.
pub const GOOD_DAY: u32 = 80;
/// The reward of a contract is paid in full on so many good days, then half of it.
const FULL_DAYS: u32 = 3;
/// A refused airline asks again after so many cards.
const LATER: usize = 2;

#[derive(Clone, Debug, Default, PartialEq, Eq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Diary {
    /// Cards in the order they were played.
    pub played: Vec<Played>,
    /// Percent of all bags on the last day, `None` before the first.
    pub last_day: Option<u32>,
    /// People who signed at a crossroads in an earlier career.
    #[serde(default)]
    pub known: BTreeSet<String>,
}

#[derive(Clone, Debug, Default, PartialEq, Eq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Played {
    pub card: String,
    /// Contracts that were signed.
    pub signed: Vec<String>,
    /// Contracts that got a no, for the first time or for the second.
    #[serde(default)]
    pub refused: Vec<String>,
    /// Who got the slot, where two people asked.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub person: Option<String>,
}

#[derive(Clone, Debug)]
pub enum Tonight<'a> {
    /// The day was bad: the same timetable again, and no fresh trouble.
    Quiet,
    Card {
        dealt: Dealt<'a>,
        /// Contracts of the letter, and those that ask for the second time.
        asks: Vec<&'a str>,
    },
    /// All cards are played.
    Done,
}

/// A contract that flies at the moment.
#[derive(Clone, Copy, Debug)]
pub struct Flying<'a> {
    pub contract: &'a str,
    pub bags: u32,
    /// It was on target once.
    pub fulfilled: bool,
}

impl Diary {
    /// `wants_news`: the player asked for the next card in spite of a bad day.
    pub fn tonight<'a>(&self, hand: &[Dealt<'a>], wants_news: bool) -> Tonight<'a> {
        let Some(dealt) = hand.get(self.played.len()) else { return Tonight::Done };
        if self.last_day.is_some_and(|percent| percent < GOOD_DAY) && !wants_news {
            return Tonight::Quiet;
        }
        let tonight = dealt.letter.contracts.iter().map(String::as_str);
        let all = hand.iter().flat_map(|dealt| &dealt.letter.contracts);
        let again = all.map(String::as_str).filter(|contract| self.asks_again(contract));
        Tonight::Card { dealt: *dealt, asks: tonight.chain(again).collect() }
    }

    /// Everybody who was sent away once comes back once.
    fn asks_again(&self, contract: &str) -> bool {
        let is_in = |list: &[String]| list.iter().any(|id| id == contract);
        let refusals = self.played.iter().filter(|played| is_in(&played.refused)).count();
        let first = self.played.iter().position(|played| is_in(&played.refused));
        let has_signed = self.played.iter().any(|played| is_in(&played.signed));
        let is_time = first.is_some_and(|at| self.played.len() - at >= LATER);
        refusals == 1 && !has_signed && is_time
    }

    /// The two at a crossroads. Whoever flew elsewhere the last time comes first now.
    pub fn people<'a>(&self, dealt: &Dealt<'a>) -> Vec<&'a Person> {
        let mut people: Vec<&Person> = dealt.letter.people.iter().collect();
        people.sort_by_key(|person| self.known.contains(&person.id));
        people
    }
}

impl Calendar {
    /// Bags for which there is room on the day after the evening at this place.
    pub fn room(&self, place: usize) -> u32 {
        self.rooms.get(place).copied().unwrap_or(self.load * ROOM / 100)
    }

    /// Who leaves in peace so that `new` bags find room. Only somebody whose contract was fulfilled goes, in
    /// the order of [`Calendar::farewells`], and nobody goes who does not have to.
    pub fn leaving<'a>(&self, place: usize, flying: &[Flying<'a>], new: u32) -> Vec<&'a str> {
        let most = self.room(place);
        let mut bags = new + flying.iter().map(|one| one.bags).sum::<u32>();
        let mut leaving = Vec::new();
        for contract in &self.farewells {
            let one = flying.iter().find(|one| one.contract == contract && one.fulfilled);
            let Some(one) = one.filter(|_| bags > most) else { continue };
            bags -= one.bags;
            leaving.push(one.contract);
        }
        leaving
    }
}

/// What a contract pays on a good day after so many good ones.
pub fn reward(full: u32, good_days: u32) -> u32 {
    if good_days < FULL_DAYS { full } else { full / 2 }
}
