//! What comes tonight. A career keeps a diary: which cards were played, who has signed, who was refused,
//! and how each day went. From that and the hand of the airport follows everything else.

use std::collections::{BTreeMap, BTreeSet};

use serde::{Deserialize, Serialize};

use crate::evening::deal::{Dealt, ROOM};
use crate::evening::{Calendar, Letter, Person};
use crate::wish::Wish;

/// Below so many percent of all bags nobody wants to hear news.
pub const GOOD_DAY: u32 = 80;
/// The reward of a contract is paid in full on so many good days, then half of it.
pub const FULL_DAYS: u32 = 3;
/// A refused airline asks again after so many cards.
const LATER: usize = 2;
/// So many ask on an evening after the last card.
const LAST_ASKS: usize = 2;
/// So many ask on any evening, the new ones among them.
const MOST_ASKS: usize = 3;
/// Below so many percent the hall is one great jam, and new planes would only bury it.
const JAMMED: u32 = 50;
/// Nobody asks again for what somebody else has asked for within so many evenings.
const NIGHTS: u32 = 3;

#[derive(Clone, Debug, Default, PartialEq, Eq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Diary {
    /// Cards in the order they were played.
    pub played: Vec<Played>,
    /// Percent of all bags on the last day, `None` before the first.
    pub last_day: Option<u32>,
    /// Contracts that come on another evening: there was no room for them, or they left after bad days.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub waiting: Vec<String>,
    /// Contracts that were fulfilled once and left after bad days. They help to fill the last day.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub friends: Vec<String>,
    /// The card on the table, from the evening until its day is over. Nothing on a quiet evening.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub tonight: Option<Played>,
    /// Nobody brings news tonight, see [`Tonight::Quiet`].
    #[serde(default)]
    pub is_quiet: bool,
    /// Airlines that took their planes home tonight, content.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub left: Vec<String>,
    /// Who got the slot at a crossroads, by contract.
    #[serde(default, skip_serializing_if = "BTreeMap::is_empty")]
    pub people: BTreeMap<String, String>,
    /// Letters that each contract has written so far.
    #[serde(default, skip_serializing_if = "BTreeMap::is_empty")]
    pub asked: BTreeMap<String, u32>,
    /// What the contracts want that asked again: the first wish of their entry without a note here.
    #[serde(default, skip_serializing_if = "BTreeMap::is_empty")]
    pub turns: BTreeMap<String, Turn>,
    /// Wishes that were told lately, with the day of the evening.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub told: Vec<(u32, Wish)>,
    /// Percent of each contract on the last day it flew.
    #[serde(default, skip_serializing_if = "BTreeMap::is_empty")]
    pub percents: BTreeMap<String, u32>,
    /// They left after the last day, and nobody who has just left writes the next evening.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub resting: Vec<String>,
    /// The last evening was a quiet one. The next is not, however the day was.
    #[serde(default)]
    pub was_quiet: bool,
}

/// Which of its wishes somebody has who asks again.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Turn {
    /// The second one: the first was told by somebody else lately.
    Other,
    /// None at all: both were told lately.
    Plain,
}

#[derive(Clone, Debug, Default, PartialEq, Eq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Played {
    /// Empty when all cards were played before.
    pub card: String,
    /// The card that would have come with this letter, when somebody unexpected took its place.
    #[serde(default, skip_serializing_if = "String::is_empty")]
    pub instead_of: String,
    /// Contracts that were signed.
    pub signed: Vec<String>,
    /// Contracts that got a no, for the first time or for the second.
    #[serde(default)]
    pub refused: Vec<String>,
}

#[derive(Clone, Debug)]
pub enum Tonight<'a> {
    /// The day was bad: the same timetable again, and no fresh trouble.
    Quiet,
    Card {
        dealt: Dealt<'a>,
        /// Contracts of the letter, those that ask for the second time, and those that waited.
        asks: Vec<&'a str>,
    },
    /// All cards are played. Whoever was never on target asks until it is, so that no goal gets out of
    /// reach: a few at a time, and those first who have written least.
    Done { asks: Vec<&'a str> },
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
    /// Whether this card is on the table or was, or somebody came in its place: its people have written all the
    /// same, and what hangs on them goes on.
    pub fn has_seen(&self, card: &str) -> bool {
        self.played
            .iter()
            .chain(&self.tonight)
            .any(|played| played.card == card || played.instead_of == card)
    }

    /// `wants_news`: the player asked for the next card in spite of a bad day. `is_open` says of a contract
    /// that it was never on target.
    pub fn tonight<'a>(
        &self,
        hand: &[Dealt<'a>],
        wants_news: bool,
        is_open: impl Fn(&str) -> bool,
    ) -> Tonight<'a> {
        let is_bad = self.last_day.is_some_and(|percent| percent < GOOD_DAY);
        let is_jammed = self.last_day.is_some_and(|percent| percent < JAMMED);
        if is_bad && (!self.was_quiet || is_jammed) && !wants_news {
            return Tonight::Quiet;
        }
        let all = hand.iter().flat_map(|dealt| &dealt.letter.contracts).map(String::as_str);
        // One at a time: an airport that has just lost four of them could not carry all four. For the last
        // day everybody is invited who finds room, but never more than a few with the new ones.
        let is_last = self.played.len() + 1 >= hand.len();
        let most = if is_last { usize::MAX } else { 1 };
        let is_resting = |id: &str| self.resting.iter().any(|one| one == id);
        let waiting = self.waiting.iter().filter(|id| !self.asks_again(id) && !is_resting(id));
        let waiting = waiting.take(most);
        let friends = self.friends.iter().filter(|id| is_last && !is_resting(id));
        let known = |id: &String| all.clone().find(|known| known == id);
        let back = all.clone().filter(|id| self.asks_again(id));
        let back = back.chain(waiting.chain(friends).filter_map(known));
        let Some(dealt) = hand.get(self.played.len()) else {
            let mut asks: Vec<&str> =
                all.clone().filter(|id| is_open(id) && !is_resting(id)).collect();
            asks.sort_by_key(|id| self.letters_of(id));
            asks.truncate(LAST_ASKS);
            return Tonight::Done { asks };
        };
        let tonight = dealt.letter.contracts.iter().map(String::as_str);
        let back = back.take(MOST_ASKS.saturating_sub(dealt.letter.contracts.len()));
        Tonight::Card { dealt: *dealt, asks: tonight.chain(back).collect() }
    }

    /// Writes down what became of everybody who asked. Those in [`Night::waiting`] ask again on
    /// another evening, like a contract that left after bad days.
    pub fn answer(&mut self, night: &Night, refused: &[&str]) {
        let has_asked = |id: &str| {
            [&night.coming, &night.waiting].iter().any(|list| list.contains(&id))
                || refused.contains(&id)
        };
        // Whoever found no room goes to the end, so that a smaller one has a turn.
        self.waiting.retain(|id| !has_asked(id));
        self.friends.retain(|id| !has_asked(id));
        self.let_down(&night.waiting);
    }

    /// These want to come again, see [`Diary::tonight`].
    pub fn let_down(&mut self, contracts: &[&str]) {
        for contract in contracts {
            if !self.waiting.iter().any(|id| id == contract) {
                self.waiting.push((*contract).to_owned());
            }
        }
    }

    /// Whether somebody has asked for the same kind of thing within the last three evenings.
    pub(crate) fn has_heard(&self, day: u32, wish: &Wish) -> bool {
        let lately = self.told.iter().filter(|(told, _)| told + NIGHTS > day);
        lately.into_iter().any(|(_, told)| told.is_like(wish))
    }

    /// Letters that a contract has written so far, with the one of tonight.
    pub fn letters_of(&self, contract: &str) -> u32 {
        self.asked.get(contract).copied().unwrap_or(0)
    }

    /// Contracts that asked before.
    pub(crate) fn again(&self) -> BTreeSet<String> {
        let more = self.asked.iter().filter(|(_, letters)| **letters > 1);
        more.map(|(id, _)| id.clone()).collect()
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

    /// The two at a crossroads. Whoever flew elsewhere the last time comes first now: `flags` is what the
    /// player remembers.
    pub fn people<'a>(letter: &'a Letter, flags: &BTreeSet<String>) -> Vec<&'a Person> {
        let mut people: Vec<&Person> = letter.people.iter().collect();
        people.sort_by_key(|person| flags.contains(&Self::flag_of(&person.id)));
        people
    }

    /// How it is remembered that somebody got a slot.
    pub fn flag_of(person: &str) -> String {
        format!("flew_{person}")
    }

    /// Whether tonight was planned already.
    pub(crate) fn is_open(&self) -> bool {
        self.is_quiet || self.tonight.is_some()
    }

    /// The answer to a contract that asks tonight.
    pub(crate) fn write_down(&mut self, contract: &str, is_signed: bool) {
        let Some(tonight) = &mut self.tonight else { return };
        let list = if is_signed { &mut tonight.signed } else { &mut tonight.refused };
        list.push(contract.to_owned());
    }
}

/// Who comes and who goes on an evening.
#[derive(Clone, Debug, Default, PartialEq, Eq)]
pub struct Night<'a> {
    /// They fulfilled their contract, and somebody else needs the room.
    pub leaving: Vec<&'a str>,
    pub coming: Vec<&'a str>,
    /// No room tonight, see [`Diary::waiting`].
    pub waiting: Vec<&'a str>,
}

impl Night<'_> {
    /// Those who leave, to be told of when the night is over.
    pub fn leaving(&self) -> Vec<String> {
        self.leaving.iter().map(|id| (*id).to_owned()).collect()
    }
}

impl Calendar {
    /// Finds room for `guests`, bags that fly in any case, and for one after the other of `asks`. No day has
    /// more bags than the day of the goal may have, so somebody may have to ask again.
    pub fn night<'a>(
        &self,
        place: usize,
        flying: &[Flying<'a>],
        guests: u32,
        asks: &[Flying<'a>],
    ) -> Night<'a> {
        let mut night = Night::default();
        let mut here = flying.to_vec();
        let mut fixed = guests;
        let nobody = Flying { contract: "", bags: 0, fulfilled: false };
        for ask in std::iter::once(&nobody).chain(asks) {
            let leaving = self.leaving(place, &here, fixed + ask.bags);
            let stay = here.iter().filter(|one| !leaving.contains(&one.contract));
            let bags = fixed + ask.bags + stay.map(|one| one.bags).sum::<u32>();
            if ask.bags > 0 && bags > self.load * ROOM / 100 {
                night.waiting.push(ask.contract);
                continue;
            }
            here.retain(|one| !leaving.contains(&one.contract));
            night.leaving.extend(leaving);
            if ask.bags > 0 {
                fixed += ask.bags;
                night.coming.push(ask.contract);
            }
        }
        // A big one that went last may have made room enough for one that went before.
        let bags_of =
            |id: &str| flying.iter().find(|one| one.contract == id).map_or(0, |one| one.bags);
        let mut bags = fixed + here.iter().map(|one| one.bags).sum::<u32>();
        night.leaving.retain(|id| {
            let stays = bags + bags_of(id) <= self.room(place);
            bags += if stays { bags_of(id) } else { 0 };
            !stays
        });
        night
    }

    /// Bags for which there is room on the day after the evening at this place.
    pub fn room(&self, place: usize) -> u32 {
        self.rooms.get(place).copied().unwrap_or(self.load * ROOM / 100)
    }

    /// Who leaves in peace so that `new` bags find room. Only somebody whose contract was fulfilled goes, in
    /// the order of [`Calendar::farewells`], and nobody goes who does not have to. When all cards are played
    /// anybody may go, so that whoever waits has a turn.
    fn leaving<'a>(&self, place: usize, flying: &[Flying<'a>], new: u32) -> Vec<&'a str> {
        let most = self.room(place);
        let mut bags = new + flying.iter().map(|one| one.bags).sum::<u32>();
        let mut leaving = Vec::new();
        let is_over = place >= self.evenings.len();
        let last = self.evenings.iter().flat_map(|evening| &evening.letter.contracts);
        let last = last.filter(|id| is_over && !self.farewells.contains(id));
        for contract in self.farewells.iter().chain(last) {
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
