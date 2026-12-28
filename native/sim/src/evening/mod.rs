//! Evenings as content: `content/evenings/<airport>.json` has the hand of an airport, one card for each
//! evening. A card has a headline, what the hands will do, and a letter with the contracts that are
//! signed. [`check`] finds what is wrong with a hand, [`deal`] puts it in an order for one career,
//! [`diary`] says what comes tonight. None of these touches a world: whoever plays a calendar takes the
//! [`Calendar::content`] of an evening and signs what the letter says. [`night`] does that for a [`crate::World`].

use std::collections::{BTreeMap, BTreeSet};

use serde::{Deserialize, Serialize};
use serde_json::Value;

use crate::content::{Content, FlightDef, Names};
use crate::evening::diary::Turn;
use crate::fuse::Spell;
use crate::grid::Area;
use crate::part::PartKind;
use crate::wish::Wish;

mod again;
pub mod check;
pub mod deal;
pub mod diary;
pub mod night;

/// What kind of evening it is, in one word above the card.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Headline {
    /// The first evening of an airport.
    Open,
    /// Somebody has a wish.
    Client,
    /// Something new to build with.
    Part,
    /// Two people want one slot.
    Crossroads,
    /// The first plane that lands full.
    Homeward,
    /// Something happens tomorrow, and it is known tonight.
    News,
    Story,
    /// Somebody comes for one day.
    Guest,
    /// Something is forbidden for a day.
    Rule,
    Breather,
    Reunion,
    /// The last evening: the goal is within reach.
    Finale,
}

/// What the player does with the machine.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Hands {
    Lay,
    Detour,
    Hold,
    Slow,
    Gather,
    Split,
    Trace,
    Strengthen,
    Screen,
    Repair,
    Hurry,
    Sort,
    Reroute,
    Separate,
    Pairs,
    Shape,
    Stack,
    Carry,
    Shrink,
    /// Nothing may stand, so it has to ride.
    Round,
    /// The hall draws little for a while, or all day.
    Silence,
    Starve,
    /// Islands, and only carts between them.
    Ferry,
    /// Two streams on one floor, one against the other.
    Reverse,
    /// What rides together.
    Pack,
}

/// The hours of a flight from this evening on, where they are not those of the airport.
#[derive(Clone, Debug, Default, PartialEq, Eq, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Hours {
    pub checkin: Option<(u32, u32)>,
    pub open: Option<u32>,
    pub close: Option<u32>,
    pub bags: Option<u32>,
    pub stand: Option<u8>,
    pub hall: Option<u8>,
    /// Nobody changes planes for it.
    #[serde(default)]
    pub alone: bool,
}

/// One of two people who want the same slot. Whoever is refused flies from somewhere else.
#[derive(Clone, Debug, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Person {
    pub id: String,
    pub wish: Wish,
    #[serde(default)]
    pub hours: BTreeMap<String, Hours>,
}

/// What is signed on an evening.
#[derive(Clone, Debug, Default, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Letter {
    pub contracts: Vec<String>,
    /// It comes on this evening at the earliest, counted from 1: before that there is no money for it, or
    /// too much to learn at once.
    #[serde(default)]
    pub from: usize,
    /// What the airlines bring along to build with, beside the stamps.
    #[serde(default)]
    pub parts: Vec<PartKind>,
    /// Wishes by contract.
    #[serde(default)]
    pub wishes: BTreeMap<String, Wish>,
    /// Hours by flight.
    #[serde(default)]
    pub hours: BTreeMap<String, Hours>,
    /// Flights of earlier letters that fly with so many bags from this evening on.
    #[serde(default)]
    pub grown: BTreeMap<String, u32>,
    /// The first contract is for one of these two.
    #[serde(default)]
    pub people: Vec<Person>,
}

/// How a contract flies that asks for the second time: whoever comes back wants something else.
#[derive(Clone, Debug, Default, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Again {
    /// Nothing beside its bags without one.
    #[serde(default)]
    pub wish: Option<Wish>,
    /// When somebody else has asked for that lately.
    #[serde(default)]
    pub or: Option<Wish>,
    #[serde(default)]
    pub hours: BTreeMap<String, Hours>,
}

impl Again {
    pub fn wish_at(&self, turn: Option<Turn>) -> Option<&Wish> {
        match turn {
            None => self.wish.as_ref(),
            Some(Turn::Other) => self.or.as_ref(),
            Some(Turn::Plain) => None,
        }
    }
}

/// What is otherwise on the one day after an evening.
#[derive(Clone, Debug, Default, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct DayRules {
    /// Ground that is taped off: nothing new is built there, and what stands there stands still.
    #[serde(default)]
    pub tape: Vec<Area>,
    /// Parts that do not run.
    #[serde(default)]
    pub rests: Vec<PartKind>,
    #[serde(default)]
    pub sooner: Option<Sooner>,
    /// Seconds before its door opens that a flight gets its gate, for all that wait for one anyway.
    #[serde(default)]
    pub announce: Option<u32>,
    /// Hours with less power, or more.
    #[serde(default)]
    pub spells: Vec<Spell>,
}

/// What is otherwise from an evening on, until the last bag.
#[derive(Clone, Debug, Default, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Stays {
    /// Ground under a hand of water: nothing that keeps bags stands there.
    #[serde(default)]
    pub damp: Vec<Area>,
    /// The fuse of the building holds so much.
    #[serde(default)]
    pub fuse: Option<u32>,
}

/// Gates that open after this second open and close so many seconds sooner.
#[derive(Clone, Copy, Debug, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Sooner {
    pub after: u32,
    pub seconds: u32,
}

/// A card. The name of its texts is its `id`: `EVENING_FIRST_BELT`, `EVENING_FIRST_BELT_TEXT`.
#[derive(Clone, Debug, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Evening {
    pub id: String,
    pub headline: Headline,
    pub hands: Vec<Hands>,
    /// It keeps its place in every career.
    #[serde(default)]
    pub pinned: bool,
    /// A reserve card has none: it takes over the letter of the card it comes for.
    #[serde(default)]
    pub letter: Letter,
    /// Planes that come for this one day.
    #[serde(default)]
    pub guests: Vec<FlightDef>,
    /// Cards with a wish that was tried on a day like this one. For the reserve, see [`Calendar::deal`].
    #[serde(default)]
    pub beside: Vec<String>,
    /// What happens on the day after it, by the names of `content/incidents.json`.
    #[serde(default)]
    pub incidents: Vec<String>,
    #[serde(default)]
    pub day: DayRules,
    #[serde(default)]
    pub stays: Stays,
    /// Minutes for plan, day and report, as the author thinks.
    pub minutes: u32,
}

/// The hand of an airport.
#[derive(Clone, Debug, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Calendar {
    pub airport: String,
    /// Bags that fly on the day of the goal. No day has more than [`deal::ROOM`] percent of that.
    pub load: u32,
    /// Bags above which somebody leaves, for every evening but the last. So the farewells do not all fall on
    /// the end.
    pub rooms: Vec<u32>,
    /// Contracts whose airlines leave in peace when there is no more room, the first ones first.
    pub farewells: Vec<String>,
    pub evenings: Vec<Evening>,
    /// Contracts that have to be fulfilled once.
    pub goal: usize,
    /// Building works can be had from this evening on, counted from 1: before that nobody has missed one.
    #[serde(default)]
    pub works: usize,
    /// What the airlines want that ask once more, by contract.
    pub again: BTreeMap<String, Again>,
    /// Cards that may come in place of one that is not pinned. Those that did not come after the last one.
    #[serde(default)]
    pub reserve: Vec<Evening>,
}

impl Calendar {
    /// Reads a calendar for the airport of `content` and refuses one with a mistake in it.
    pub fn read(text: &str, content: &Content) -> Result<Self, String> {
        let id = &content.airport.id;
        let fail = |why: String| format!("evenings/{id}.json: {why}");
        let mut file: Value = serde_json::from_str(text).map_err(|why| fail(why.to_string()))?;
        Names::of(&content.airport).number(&mut file).map_err(fail)?;
        let calendar: Self = serde_json::from_value(file).map_err(|why| fail(why.to_string()))?;
        let problems = calendar.check(content);
        if problems.is_empty() { Ok(calendar) } else { Err(fail(problems.join("\n"))) }
    }

    pub fn card(&self, id: &str) -> Option<&Evening> {
        self.evenings.iter().chain(&self.reserve).find(|evening| evening.id == id)
    }

    /// The letter in which a contract asks for the first time.
    pub fn letter_of(&self, contract: &str) -> Option<&Letter> {
        let mut letters = self.evenings.iter().map(|evening| &evening.letter);
        letters.find(|letter| letter.contracts.iter().any(|id| id == contract))
    }

    /// Whether two people want the slot of this contract.
    pub fn is_crossroads(&self, contract: &str) -> bool {
        self.letter_of(contract).is_some_and(|letter| {
            !letter.people.is_empty() && letter.contracts.first().is_some_and(|id| id == contract)
        })
    }

    /// Writes down how the contracts fly that asked before.
    pub(crate) fn write_again(
        &self,
        content: &mut Content,
        again: &BTreeSet<String>,
        turns: &BTreeMap<String, Turn>,
    ) {
        for (id, change) in self.again.iter().filter(|(id, _)| again.contains(*id)) {
            let wish = change.wish_at(turns.get(id).copied()).into_iter();
            let wishes = wish.map(|wish| (id.clone(), wish.clone())).collect();
            let letter = Letter { wishes, hours: change.hours.clone(), ..Letter::default() };
            let contracts = &mut content.airport.contracts;
            let mine = contracts.iter_mut().find(|contract| contract.id == *id);
            mine.into_iter().for_each(|contract| contract.wish = None);
            letter.write_into(content, None);
        }
    }
}

impl Evening {
    /// Bags of the planes that come for one day.
    pub fn guest_bags(&self) -> u32 {
        self.guests.iter().map(FlightDef::all_bags).sum()
    }
}

/// Seconds that the last bag has at least where a plane leaves sooner.
const WAY: u32 = 20;

impl Letter {
    /// Writes the wishes and hours of this letter into the airport. `person` is who was chosen where two
    /// people asked.
    pub fn write_into(&self, content: &mut Content, person: Option<&str>) {
        let person = self.people.iter().find(|one| Some(one.id.as_str()) == person);
        let hours = self.hours.iter().chain(person.iter().flat_map(|person| &person.hours));
        for (code, hours) in hours {
            let flight = content.airport.flights.iter_mut().find(|flight| flight.code == *code);
            flight.into_iter().for_each(|flight| hours.write_into(flight));
        }
        let first = self.contracts.first().zip(person).map(|(first, person)| (first, &person.wish));
        for (id, wish) in self.wishes.iter().chain(first) {
            let airport = &mut content.airport;
            let contract = airport.contracts.iter_mut().find(|contract| contract.id == *id);
            let Some(contract) = contract else { continue };
            contract.wish = Some(wish.clone());
            // Whoever wants something of the way knows the gate in the morning.
            let flights = airport.flights.iter_mut();
            let mine = flights.filter(|flight| contract.flights.contains(&flight.code));
            mine.for_each(|flight| flight.announce = None);
        }
    }
}

impl Letter {
    /// Everybody else brings more people for the last day.
    pub fn grow(&self, content: &mut Content) {
        for flight in &mut content.airport.flights {
            flight.bags = self.grown.get(&flight.code).copied().unwrap_or(flight.bags);
        }
    }
}

impl Stays {
    /// Writes them into the airport of this day and of every one after it.
    pub fn write_into(&self, content: &mut Content) {
        let airport = &mut content.airport;
        airport.damp.extend(&self.damp);
        if self.fuse.is_some() {
            (airport.power, airport.first_power) = (self.fuse, None);
        }
    }
}

impl DayRules {
    /// Writes them into the airport of this one day.
    pub fn write_into(&self, content: &mut Content) {
        let airport = &mut content.airport;
        airport.tape.extend(&self.tape);
        airport.rests.extend(&self.rests);
        airport.spells.extend(&self.spells);
        if let Some(seconds) = self.announce {
            let late = airport.flights.iter_mut().filter_map(|flight| flight.announce.as_mut());
            late.for_each(|before| *before = seconds);
        }
        let Some(sooner) = self.sooner else { return };
        for flight in airport.flights.iter_mut().filter(|flight| flight.open > sooner.after) {
            flight.open -= sooner.seconds;
            flight.close -= sooner.seconds;
            flight.checkin.1 = flight.checkin.1.min(flight.close - WAY);
        }
    }
}

impl Hours {
    pub fn write_into(&self, flight: &mut FlightDef) {
        fn write<T: Copy>(value: &mut T, new: Option<T>) {
            *value = new.unwrap_or(*value);
        }
        write(&mut flight.checkin, self.checkin);
        write(&mut flight.open, self.open);
        write(&mut flight.close, self.close);
        write(&mut flight.bags, self.bags);
        write(&mut flight.stand, self.stand);
        write(&mut flight.source, self.hall);
        if self.alone {
            flight.transfers.clear();
        }
    }
}
