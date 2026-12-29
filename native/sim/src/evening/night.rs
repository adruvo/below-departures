//! A career that goes by a calendar: which card lies on the table tonight, who gets which answer, and the
//! airport as it is on the day after it.

use std::collections::{BTreeMap, BTreeSet};
use std::sync::Arc;

use serde::{Deserialize, Serialize};

use crate::books::{Books, Signed};
use crate::command::CommandError;
use crate::content::{Content, FlightDef};
use crate::evening::check::bags_of;
use crate::evening::diary::{Diary, Flying, Played, Tonight, Turn};
use crate::evening::{Calendar, Evening, Person};
use crate::event::Event;
use crate::flight::Flight;
use crate::incident::{Effect, Troubles};
use crate::report::Report;
use crate::world::{Time, World};

/// Something that is known of an airport that goes by a calendar, and changes its flights and its floor.
#[derive(Clone, Debug, Default, PartialEq, Eq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Eve {
    /// The card before the day, `None` on a quiet evening.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub card: Option<String>,
    /// The cards that were on the table, that of tonight among them.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub seen: Vec<String>,
    /// All cards are played.
    #[serde(default)]
    pub is_over: bool,
    /// Who got a slot, by contract.
    #[serde(default)]
    pub people: BTreeMap<String, String>,
    /// Contracts that asked before.
    #[serde(default, skip_serializing_if = "BTreeSet::is_empty")]
    pub again: BTreeSet<String>,
    /// Those of them who do not have the first wish of their entry.
    #[serde(default, skip_serializing_if = "BTreeMap::is_empty")]
    pub turns: BTreeMap<String, Turn>,
}

impl Calendar {
    /// The airport on the evening of `eve`, and on the day after it.
    pub(crate) fn turn<'a>(&'a self, base: &Content, eve: &'a Eve, day: u32) -> Content {
        let person = |evening: &'a Evening| {
            // Before anybody is chosen the hour is known already: both want the same.
            let first = evening.letter.people.first().map(|person| person.id.as_str());
            let contract = evening.letter.contracts.first()?;
            eve.people.get(contract).map(String::as_str).or(first)
        };
        let mut content = base.clone();
        for evening in &self.evenings {
            evening.letter.write_into(&mut content, person(evening));
            if eve.is_over || eve.card.as_ref() == Some(&evening.id) {
                evening.letter.grow(&mut content);
            }
        }
        self.write_again(&mut content, &eve.again, &eve.turns);
        content.airport.goal = self.goal as u32;
        // What goes wrong is written on the cards, until the last of them was played.
        if !eve.is_over {
            content.airport.troubles = None;
        }
        for card in eve.seen.iter().filter_map(|id| self.card(id)) {
            card.stays.write_into(&mut content);
        }
        if let Some(card) = eve.card.as_ref().and_then(|id| self.card(id)) {
            card.day.write_into(&mut content);
            let guests = card.guests.iter().map(|flight| flight.code.clone());
            content.airport.guests = guests.collect();
            if self.epilogue.as_ref().is_some_and(|last| last.id == card.id) {
                content.airport.alone.clone_from(&card.letter.contracts);
            }
            let kinds = card.incidents.clone();
            if !kinds.is_empty() {
                content.airport.troubles = Some(Troubles { from_day: day, every: u32::MAX, kinds });
            }
        }
        content
    }

    /// Contracts of the cards that were on target once.
    pub fn fulfilled(&self, has_fulfilled: impl Fn(&str) -> bool) -> usize {
        let all = self.evenings.iter().flat_map(|evening| &evening.letter.contracts);
        all.filter(|id| has_fulfilled(id)).count()
    }
}

impl World {
    /// The first evening of an airport. It goes by its calendar when it has one.
    pub fn career(content: Arc<Content>, seed: u64) -> Self {
        let mut world = Self::new(content, seed);
        if world.base.calendar.is_some() {
            world.books.diary = Some(Diary::default());
            world.prepare_day();
        }
        world
    }

    /// The calendar this career goes by, `None` where three letters lie on the table every evening.
    pub fn calendar(&self) -> Option<Arc<Calendar>> {
        self.books.diary.as_ref()?;
        self.base.calendar.clone()
    }

    /// Lays the card of tonight on the table, once an evening, and turns the airport to it.
    pub(crate) fn turn_page(&mut self, wants_news: bool) {
        let Some((calendar, mut diary)) = self.calendar().zip(self.books.diary.clone()) else {
            return;
        };
        self.take_content();
        if diary.is_open() {
            return;
        }
        if let Some(card) = self.epilogue_of(&calendar) {
            return self.come_home(&calendar, diary, card);
        }
        let hand = calendar.deal(self.seed);
        // What did not come in between comes after the last card.
        let mut later = calendar.reserve.iter().filter(|card| !diary.has_seen(&card.id));
        let later = later.next();
        let mut instead_of = String::new();
        let card = match diary.tonight(&hand, wants_news, |id| !self.books.has_fulfilled(id)) {
            Tonight::Quiet => {
                diary.is_quiet = true;
                self.books.offers.clear();
                self.books.diary = Some(diary);
                return;
            }
            Tonight::Card { dealt, asks } => {
                self.invite(&calendar, &mut diary, &asks, Some(dealt.card));
                let base = Arc::clone(&self.base);
                dealt.letter.parts.iter().for_each(|part| self.books.receive(&base, *part));
                let is_own = |card: &&Evening| std::ptr::eq(&card.letter, dealt.letter);
                let own = calendar.evenings.iter().find(is_own).map(|card| card.id.clone());
                instead_of = own.filter(|id| *id != dealt.card.id).unwrap_or_default();
                Some(dealt.card)
            }
            Tonight::Done { asks } => {
                self.invite(&calendar, &mut diary, &asks, later);
                later
            }
        };
        let card = card.map(|card| card.id.clone()).unwrap_or_default();
        diary.tonight = Some(Played { card, instead_of, ..Played::default() });
        self.books.diary = Some(diary);
        self.take_content();
    }

    /// Finds out who may ask tonight. Whoever has to make room for guests leaves at once.
    pub(super) fn invite(
        &mut self,
        calendar: &Calendar,
        diary: &mut Diary,
        asks: &[&str],
        card: Option<&Evening>,
    ) {
        let guests = card.map_or(0, Evening::guest_bags);
        let content = self.content_with(diary, asks, card);
        // Whoever waited for a building work calls as soon as it stands.
        let called = content.airport.contracts.iter().filter(|contract| {
            contract.needs.as_ref().is_some_and(|work| self.books.works.contains(work))
                // A machine that came along in the van brings nobody before the hall can carry them.
                && diary.played.len() + 1 >= calendar.works
        });
        let asks = asks.iter().copied().chain(called.map(|contract| contract.id.as_str()));
        let asks: Vec<Flying> = asks
            .filter(|id| !self.books.has_signed(id))
            .map(|contract| Flying {
                contract,
                bags: bags_of(&content, contract),
                fulfilled: false,
            })
            .collect();
        let place = diary.played.len();
        let flying = self.flying(&content);
        let night = calendar.night(place, &flying, guests, &asks);
        diary.answer(&night, &[]);
        for contract in &night.coming {
            *diary.asked.entry((*contract).to_owned()).or_default() += 1;
        }
        self.choose_wishes(calendar, diary, &content, &night.coming);
        self.books.offers = night.coming.iter().map(|id| (*id).to_owned()).collect();
        diary.left = calendar.night(place, &flying, guests, &[]).leaving();
        diary.left.iter().for_each(|id| self.leave(id));
    }

    /// The airport after this card: planes can have more bags on it, and whoever asks again has other hours.
    fn content_with(&self, diary: &Diary, asks: &[&str], card: Option<&Evening>) -> Arc<Content> {
        let mut diary = diary.clone();
        let card = card.map(|card| card.id.clone()).unwrap_or_default();
        diary.tonight = Some(Played { card, ..Played::default() });
        for contract in asks {
            *diary.asked.entry((*contract).to_owned()).or_default() += 1;
        }
        Books { diary: Some(diary), ..self.books.clone() }.content_of(&self.base)
    }

    /// The airport of tonight, after something about it has changed.
    pub(super) fn take_content(&mut self) {
        self.content = self.books.content_of(&self.base);
        self.layout.take_a_day_off(&self.content.airport);
        self.knowledge = None;
    }

    /// Who flies at the moment.
    fn flying<'a>(&self, content: &'a Content) -> Vec<Flying<'a>> {
        let one = |signed: &Signed| {
            let contract = content.contract(&signed.contract)?.id.as_str();
            let bags = bags_of(content, contract);
            Some(Flying { contract, bags, fulfilled: signed.stamped })
        };
        let here = self.books.signed.iter().filter(|signed| content.flies(&signed.contract));
        here.filter_map(one).collect()
    }

    /// Who would take their planes home in peace, so that this contract finds room.
    pub fn farewells_for(&self, contract: &str) -> Vec<String> {
        let Some((calendar, diary)) = self.calendar().zip(self.books.diary.as_ref()) else {
            return Vec::new();
        };
        let airport = &self.content.airport;
        let guests = airport.flights.iter().filter(|flight| airport.guests.contains(&flight.code));
        let guests = guests.map(FlightDef::all_bags).sum();
        let ask = Flying { contract, bags: bags_of(&self.content, contract), fulfilled: false };
        let flying = self.flying(&self.content);
        calendar.night(diary.played.len(), &flying, guests, &[ask]).leaving()
    }

    /// The two who want the slot of a contract, nobody where it is given or there is only one. When it is
    /// free again only the one asks who did not have it the last time.
    pub fn people_for(&self, contract: &str) -> Vec<&Person> {
        let Some(diary) = &self.books.diary else { return Vec::new() };
        let Some(calendar) = &self.base.calendar else { return Vec::new() };
        if self.books.has_signed(contract) || !calendar.is_crossroads(contract) {
            return Vec::new();
        }
        let letter = calendar.letter_of(contract);
        let mut people = letter
            .map(|letter| Diary::people(letter, &self.books.memory.flags))
            .unwrap_or_default();
        people.retain(|one| diary.people.get(contract) != Some(&one.id));
        people
    }

    /// The flights of a contract as they would be if this one got the slot.
    pub fn hours_for(&self, contract: &str, person: &str) -> Vec<FlightDef> {
        let mut books = self.books.clone();
        let Some(diary) = &mut books.diary else { return Vec::new() };
        diary.people.insert(contract.to_owned(), person.to_owned());
        let content = books.content_of(&self.base);
        let codes = content.contract(contract).map(|contract| contract.flights.as_slice());
        let codes = codes.unwrap_or_default().iter();
        let flights = codes.filter_map(|code| content.flight_id(code));
        flights.map(|id| content.airport.flights[usize::from(id)].clone()).collect()
    }

    /// Whether the slot of a contract is for this one to take.
    pub(crate) fn check_person(&self, contract: &str, person: &str) -> Result<(), CommandError> {
        let is_there = self.people_for(contract).iter().any(|one| one.id == person);
        if is_there { Ok(()) } else { Err(CommandError::NotOffered) }
    }

    /// Signs a contract that is on offer, for the first of two people when nobody was chosen.
    pub(crate) fn sign(&mut self, contract: &str, person: Option<&str>) {
        let first = self.people_for(contract).first().map(|person| person.id.clone());
        if let Some(person) = person.map(str::to_owned).or(first) {
            self.choose(contract, &person);
        }
        let leaving = self.farewells_for(contract);
        if self.books.sign(contract).is_err() {
            return;
        }
        leaving.iter().for_each(|id| self.leave(id));
        if let Some(diary) = &mut self.books.diary {
            diary.left.extend(leaving);
            diary.write_down(contract, true);
        }
        self.schedule(contract);
        self.go_on_with_stories();
        self.deal_gates();
        self.stand_in_line();
        self.events.push(Event::ContractSigned { contract: contract.to_owned() });
    }

    /// Writes down whose slot it is, before the contract is signed.
    fn choose(&mut self, contract: &str, person: &str) {
        if let Some(diary) = &mut self.books.diary {
            diary.people.insert(contract.to_owned(), person.to_owned());
        }
        self.books.memory.flags.insert(Diary::flag_of(person));
        self.take_content();
    }

    pub(crate) fn refuse(&mut self, contract: &str) {
        self.books.offers.retain(|offer| offer != contract);
        if let Some(diary) = &mut self.books.diary {
            diary.write_down(contract, false);
        }
    }

    /// An airline that is content takes its planes home. Its contract stays counted.
    fn leave(&mut self, contract: &str) {
        self.books.signed.retain(|signed| signed.contract != contract);
        self.books.stamped_before.insert(contract.to_owned());
        let content = Arc::clone(&self.content);
        let codes = content.contract(contract).map(|contract| contract.flights.as_slice());
        let flights = codes.unwrap_or_default().iter().filter_map(|code| content.flight_id(code));
        let flights: Vec<u8> = flights.collect();
        flights.iter().for_each(|id| Flight::cancel(self.flights.get_mut(*id)));
        self.find_others(&flights);
    }

    /// What was to happen to one of these flights happens to somebody else.
    fn find_others(&mut self, gone: &[u8]) {
        let hits = |effect: &Effect| effect.flight().is_some_and(|flight| gone.contains(&flight));
        let ids = self.effects.iter().filter(|active| hits(&active.effect));
        let mut ids: Vec<String> = ids.map(|active| active.by.clone()).collect();
        ids.dedup();
        ids.iter().for_each(|id| self.announce_again(id));
    }

    pub(crate) fn check_news(&self) -> Result<(), CommandError> {
        let is_quiet = self.books.diary.as_ref().is_some_and(|diary| diary.is_quiet);
        let is_time = self.time == Time::Night && is_quiet;
        if is_time { Ok(()) } else { Err(CommandError::NotNow) }
    }

    pub(crate) fn hear_news(&mut self) {
        if let Some(diary) = &mut self.books.diary {
            diary.is_quiet = false;
        }
        self.plan_day(true);
    }

    /// The airport opens: whoever got no answer has heard a no.
    pub(crate) fn close_letters(&mut self) {
        let open = std::mem::take(&mut self.books.offers);
        if let Some(diary) = &mut self.books.diary {
            open.iter().for_each(|contract| diary.write_down(contract, false));
        }
    }

    /// How the day went: the card is played, some have lost their patience, and there may be no news
    /// tomorrow.
    pub(crate) fn write_diary(&mut self, report: &Report) {
        let gone = report.contracts.iter().map(|line| line.contract.as_str());
        let gone = gone.filter(|id| !self.books.has_signed(id));
        let (friends, let_down): (Vec<&str>, Vec<&str>) =
            gone.partition(|id| self.books.has_fulfilled(id));
        let Some(diary) = &mut self.books.diary else { return };
        diary.let_down(&let_down);
        diary.resting = let_down.iter().chain(&friends).map(|id| (*id).to_owned()).collect();
        diary.friends.extend(friends.into_iter().map(str::to_owned));
        diary.last_day = Some(report.delivered * 100 / report.planned.max(1));
        diary.played.extend(diary.tonight.take());
        for line in &report.contracts {
            diary.percents.insert(line.contract.clone(), line.percent);
        }
        diary.was_quiet = std::mem::take(&mut diary.is_quiet);
    }
}

impl Books {
    /// What the calendar has to know of this evening, `None` in a career without one.
    pub(crate) fn eve(&self, calendar: &Calendar) -> Option<Eve> {
        let diary = self.diary.as_ref()?;
        let card = diary.tonight.as_ref().map(|played| played.card.clone());
        let is_over = diary.played.len() >= calendar.evenings.len();
        let seen = diary.played.iter().chain(&diary.tonight).map(|played| played.card.clone());
        Some(Eve {
            seen: seen.collect(),
            card: card.filter(|id| !id.is_empty()),
            is_over,
            people: diary.people.clone(),
            again: diary.again(),
            turns: diary.turns.clone(),
        })
    }

    /// The airport as it is for these books.
    pub(crate) fn content_of(&self, base: &Arc<Content>) -> Arc<Content> {
        let calendar = base.calendar.as_ref();
        let eve = calendar.and_then(|calendar| Some((calendar, self.eve(calendar)?)));
        eve.map_or_else(
            || Arc::clone(base),
            |(calendar, eve)| Arc::new(calendar.turn(base, &eve, self.day)),
        )
    }
}
