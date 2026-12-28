//! Mistakes in a calendar: a contract nobody signs, two planes on one stand, a goal day with too many bags.

use std::collections::{BTreeMap, BTreeSet};

use crate::content::{Content, FlightDef};
use crate::evening::deal::{self, Dealt, ROOM};
use crate::evening::diary::{Flying, Turn};
use crate::evening::{Calendar, Evening, Headline};

/// Least percent of [`Calendar::load`] on the day of the goal.
const LEAST: u32 = 95;
/// Careers that are dealt to look for trouble.
const CAREERS: u64 = 20;

impl Calendar {
    /// Problems of this calendar at its airport, empty when it is fine.
    pub(super) fn check(&self, content: &Content) -> Vec<String> {
        let mut problems = Vec::new();
        self.check_cards(&mut problems);
        self.check_contracts(content, &mut problems);
        self.check_returns(content, &mut problems);
        if problems.is_empty() {
            self.check_hours(content, &mut problems);
        }
        if problems.is_empty() {
            self.check_careers(content, &mut problems);
        }
        problems.sort();
        problems.dedup();
        problems
    }

    fn check_cards(&self, problems: &mut Vec<String>) {
        let mut ids = BTreeSet::new();
        for evening in self.evenings.iter().chain(&self.reserve) {
            if !ids.insert(&evening.id) {
                problems.push(format!("two evenings are called {}", evening.id));
            }
            if evening.hands.is_empty() || evening.minutes == 0 {
                problems.push(format!("{}: nothing to do", evening.id));
            }
        }
        for evening in &self.reserve {
            if evening.pinned || !evening.letter.contracts.is_empty() {
                problems.push(format!("{}: a reserve card with a place or a letter", evening.id));
            }
        }
        let rooms = &self.rooms;
        if rooms.len() + 1 != self.evenings.len()
            || rooms.iter().any(|room| *room > self.room(rooms.len()))
        {
            problems
                .push("room for every evening but the last, and never more than on that".into());
        }
        let is = |evening: Option<&Evening>, headline: Headline| {
            evening.is_some_and(|evening| evening.pinned && evening.headline == headline)
        };
        if !is(self.evenings.first(), Headline::Open) || !is(self.evenings.last(), Headline::Finale)
        {
            problems.push("it begins with an opening and ends with a finale, both pinned".into());
        }
    }

    fn check_contracts(&self, content: &Content, problems: &mut Vec<String>) {
        let mut signed = BTreeSet::new();
        for evening in &self.evenings {
            let letter = &evening.letter;
            let mut must = |holds: bool, what: &str| {
                if !holds {
                    problems.push(format!("{}: {what}", evening.id));
                }
            };
            let known: Vec<_> =
                letter.contracts.iter().filter_map(|id| content.contract(id)).collect();
            must(!letter.contracts.is_empty(), "nobody signs anything");
            must(known.len() == letter.contracts.len(), "a contract that does not exist");
            let mut pieces = content.airport.upstairs.values();
            let brings_piece = pieces.any(|offer| offer.with.as_ref() == Some(&evening.id));
            must(evening.pinned || !brings_piece, "it brings a piece and may be left out");
            let brings = !letter.parts.is_empty() || brings_piece;
            let brings = brings || evening.headline != Headline::Part;
            must(brings, "nothing new to build with");
            let is_sold = |part| content.airport.unlocks.iter().any(|one| one.parts.contains(part));
            must(letter.parts.iter().all(is_sold), "a part that is not for sale here");
            must(known.iter().all(|one| one.needs.is_none()), "a contract that waits for a work");
            must(
                letter.contracts.iter().all(|id| signed.insert(id)),
                "a contract for the second time",
            );
            let is_here = |id: &String| letter.contracts.contains(id);
            must(letter.wishes.keys().all(is_here), "a wish of somebody else");
            let people = &letter.people;
            let hours = people.iter().flat_map(|person| person.hours.keys());
            let is_mine = |code: &String| known.iter().any(|one| one.flights.contains(code));
            must(letter.hours.keys().chain(hours).all(is_mine), "hours of somebody else");
            let is_known = |code: &&String| {
                signed
                    .iter()
                    .filter_map(|id| content.contract(id))
                    .any(|one| one.flights.contains(*code))
            };
            must(letter.grown.keys().all(|code| is_known(&code)), "a flight grows before it flies");
            match people.as_slice() {
                [] => {}
                [one, two] => {
                    must(one.id != two.id, "one person twice");
                    must(one.wish != two.wish, "two people with one wish");
                    let is_open =
                        letter.contracts.first().is_some_and(|id| !letter.wishes.contains_key(id));
                    must(is_open, "a slot for two people with a wish of its own");
                }
                _ => must(false, "a crossroads for other than two people"),
            }
        }
        let all = content.airport.contracts.iter().filter(|contract| contract.needs.is_none());
        for contract in all.filter(|contract| !signed.contains(&contract.id)) {
            problems.push(format!("nobody signs {}", contract.id));
        }
        let first = self.evenings.first().map(|evening| &evening.letter.contracts);
        if first != Some(&content.airport.signed) {
            problems.push("the first letter has the contracts of the first morning".into());
        }
        let stays: BTreeSet<&String> =
            self.evenings.last().into_iter().flat_map(|last| &last.letter.contracts).collect();
        let mut gone = BTreeSet::new();
        for id in &self.farewells {
            if !signed.contains(id) || stays.contains(id) || !gone.insert(id) {
                problems.push(format!("{id} cannot leave"));
            }
        }
    }

    /// Everybody who may ask once more wants something else then.
    fn check_returns(&self, content: &Content, problems: &mut Vec<String>) {
        let all = || self.evenings.iter().flat_map(|evening| &evening.letter.contracts);
        if self.goal == 0 || self.goal > all().count() {
            problems.push("the goal is out of reach".into());
        }
        for id in all().filter(|id| !self.is_crossroads(id)) {
            let first = self.letter_of(id).and_then(|letter| letter.wishes.get(id));
            match self.again.get(id) {
                None => problems.push(format!("{id} asks for the same thing twice")),
                Some(again)
                    if [&again.wish, &again.or]
                        .iter()
                        .any(|one| one.is_some() && one.as_ref() == first)
                        || again
                            .wish
                            .as_ref()
                            .zip(again.or.as_ref())
                            .is_some_and(|(one, or)| one.is_like(or)) =>
                {
                    problems.push(format!("{id} has the same wish twice"));
                }
                Some(again) => {
                    let bags = |flights: &Content| bags_of(flights, id);
                    let mut there = content.clone();
                    self.write_again(&mut there, &BTreeSet::from([id.clone()]), &BTreeMap::new());
                    let is_mine = |code: &String| {
                        content.contract(id).is_some_and(|one| one.flights.contains(code))
                    };
                    if !again.hours.keys().all(is_mine) || bags(&there) > bags(content) {
                        problems.push(format!("{id} comes back with more than it had"));
                    }
                }
            }
        }
        if let Some(id) = self.again.keys().find(|id| !all().any(|one| one == *id)) {
            problems.push(format!("{id} never asked"));
        }
    }

    /// Whoever is chosen at the crossroads and whichever cards were dealt, all flights fit on the board and all
    /// wishes make sense.
    fn check_hours(&self, content: &Content, problems: &mut Vec<String>) {
        for choice in 0..2 {
            let airport = self.content(content, |evening| {
                evening.letter.people.get(choice).map(|person| person.id.as_str())
            });
            problems.extend(airport.check());
            let ids: BTreeSet<String> = self.again.keys().cloned().collect();
            let others = ids.iter().map(|id| (id.clone(), Turn::Other)).collect();
            for turns in [BTreeMap::new(), others] {
                let mut later = airport.clone();
                self.write_again(&mut later, &ids, &turns);
                let wrong = later.check().into_iter();
                problems.extend(wrong.map(|why| format!("the second time: {why}")));
            }
            for evening in self.evenings.iter().chain(&self.reserve) {
                let mut there = airport.clone();
                let is_new = |guest: &&FlightDef| content.flight_id(&guest.code).is_none();
                there.airport.flights.extend(evening.guests.iter().filter(is_new).cloned());
                evening.day.write_into(&mut there);
                problems.extend(there.check().iter().map(|why| format!("{}: {why}", evening.id)));
            }
        }
        // Two people want the same slot: at the same hour and with as many bags.
        for evening in &self.evenings {
            let slot = |person: &str| {
                let mut there = content.clone();
                evening.letter.write_into(&mut there, Some(person));
                let first = evening.letter.contracts.first().and_then(|id| there.contract(id));
                let codes = first.map(|contract| contract.flights.clone()).unwrap_or_default();
                let flights = there.airport.flights.into_iter();
                let mine = flights.filter(|flight| codes.contains(&flight.code));
                mine.map(|flight| (flight.checkin, flight.bags)).collect::<Vec<_>>()
            };
            if let [one, two] = evening.letter.people.as_slice()
                && slot(&one.id) != slot(&two.id)
            {
                problems.push(format!("{}: two people want different slots", evening.id));
            }
        }
    }

    /// The rules of dealing and the load of every day hold, whatever the seed.
    fn check_careers(&self, content: &Content, problems: &mut Vec<String>) {
        let plain: Vec<Dealt> =
            self.evenings.iter().map(|card| Dealt { card, letter: &card.letter }).collect();
        for count in 1..=plain.len() {
            if !deal::ends_well(&plain[..count]) {
                problems.push(format!(
                    "{}: too early, or a headline too often",
                    plain[count - 1].card.id
                ));
            }
        }
        for seed in 0..CAREERS {
            for choice in 0..2 {
                let hand = self.deal(seed);
                let airport = self.content(content, |evening| {
                    evening.letter.people.get(choice).map(|person| person.id.as_str())
                });
                let loads = self.loads(&hand, &airport);
                let most = self.load * ROOM / 100;
                if let Some(at) = loads.iter().position(|load| *load > most) {
                    let card = &hand[at].card.id;
                    problems.push(format!("{card}: {} bags, {most} have room", loads[at]));
                }
                if loads.last().is_none_or(|load| *load < self.load * LEAST / 100) {
                    problems.push(format!("too few bags on the day of the goal: {loads:?}"));
                }
            }
        }
    }

    /// The airport with everything this calendar changes, with `person` chosen at a crossroads.
    pub fn content<'a>(
        &'a self,
        content: &Content,
        person: impl Fn(&'a Evening) -> Option<&'a str>,
    ) -> Content {
        let mut content = content.clone();
        for evening in &self.evenings {
            evening.letter.write_into(&mut content, person(evening));
            evening.letter.grow(&mut content);
        }
        content
    }

    /// Bags on the day after each evening. `content` is that of [`Calendar::content`].
    pub fn loads(&self, hand: &[Dealt], content: &Content) -> Vec<u32> {
        let days = self.companies(hand, content).into_iter();
        let bags = |day: Vec<&str>| day.into_iter().map(|id| bags_of(content, id)).sum::<u32>();
        days.zip(hand).map(|(day, dealt)| dealt.card.guest_bags() + bags(day)).collect()
    }

    /// Who flies on the day after each evening, when everybody who has flown was satisfied.
    pub fn companies<'a>(&self, hand: &[Dealt<'a>], content: &Content) -> Vec<Vec<&'a str>> {
        let mut flying: Vec<Flying> = Vec::new();
        let mut days = Vec::new();
        for (place, dealt) in hand.iter().enumerate() {
            let new: Vec<Flying> = dealt
                .letter
                .contracts
                .iter()
                .map(|id| Flying { contract: id, bags: bags_of(content, id), fulfilled: true })
                .collect();
            let night = self.night(place, &flying, dealt.card.guest_bags(), &new);
            flying.retain(|one| !night.leaving.contains(&one.contract));
            flying.extend(new);
            days.push(flying.iter().map(|one| one.contract).collect());
        }
        days
    }
}

/// All bags of the flights of a contract.
pub fn bags_of(content: &Content, id: &str) -> u32 {
    let flights =
        content.contract(id).map(|contract| contract.flights.as_slice()).unwrap_or_default();
    let mine = content.airport.flights.iter().filter(|flight| flights.contains(&flight.code));
    mine.map(FlightDef::all_bags).sum()
}
