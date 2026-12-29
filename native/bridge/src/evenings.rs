//! The evening of a calendar and the wishes of the day.

use godot::prelude::*;
use serde::Serialize;
use sim::content::FlightDef;
use sim::evening::Hands;
use sim::evening::diary::{FULL_DAYS, GOOD_DAY, Turn};
use sim::keepsake::{self, Deed};
use sim::part::PartKind;
use sim::wish::{Progress, Wish};

use crate::SimWorld;
use crate::convert::{to_dictionary, to_variant};

/// The card on the table.
#[derive(Serialize)]
struct Tonight<'a> {
    /// Empty on a quiet evening and when all cards are played.
    card: &'a str,
    hands: &'a [Hands],
    /// What the airlines bring along to build with.
    parts: &'a [PartKind],
    /// The player may ask for the next card all the same.
    is_quiet: bool,
    /// Which one of how many, from 1.
    place: usize,
    cards: usize,
    /// Every evening of the calendar was played: from now on people come back.
    is_over: bool,
    /// Contracts that were on target once, and how many the goal needs.
    fulfilled: usize,
    goal: usize,
    /// Contracts whose airlines went home content tonight.
    left: &'a [String],
    /// So many good days a contract pays in full.
    full_days: u32,
    /// Below so many percent of all bags they pay half.
    good_day: u32,
    /// Flights that come for the one day tomorrow.
    guests: &'a [String],
    /// Tonight one of the building works is to be chosen.
    is_works_evening: bool,
}

/// Somebody who would like the slot.
#[derive(Serialize)]
struct Person<'a> {
    id: &'a str,
    wish: &'a Wish,
    /// The planes with the hours this one would like.
    flights: Vec<FlightDef>,
}

/// What signing a contract would mean tonight.
#[derive(Serialize)]
struct Offer<'a> {
    people: Vec<Person<'a>>,
    /// Contracts whose airlines would go home content to make room.
    leaving: Vec<String>,
    /// Letters it has written so far, with this one.
    letters: u32,
    /// Percent of its bags on the last day it flew, nothing when it never did.
    percent: Option<u32>,
    /// Which of its wishes it has when it asks again, nothing for the first.
    turn: Option<Turn>,
    /// It was on target once.
    was_content: bool,
}

#[derive(Serialize)]
struct Thing<'a> {
    id: &'a str,
    airport: &'a str,
    /// The card with which somebody mentions it.
    card: &'a str,
    is_heard: bool,
    is_found: bool,
    is_returned: bool,
    /// Its owner is here and asks for it.
    can_go: bool,
    deed: &'a Deed,
}

#[derive(Serialize)]
struct WishNow<'a> {
    wish: &'a Wish,
    #[serde(flatten)]
    progress: Progress,
}

#[godot_api(secondary)]
impl SimWorld {
    /// Empty in a career without a calendar.
    #[func]
    fn evening(&self) -> VarDictionary {
        let world = self.world();
        let calendar = world.calendar();
        let Some((calendar, diary)) = calendar.as_ref().zip(world.books.diary.as_ref()) else {
            return VarDictionary::new();
        };
        let id = diary.tonight.as_ref().map_or("", |played| played.card.as_str());
        let card = calendar.card(id);
        let dealt = calendar.deal(world.seed);
        let letter = dealt.iter().find(|dealt| dealt.card.id == id).map(|dealt| dealt.letter);
        let cards = calendar.evenings.len();
        to_dictionary(&Tonight {
            card: id,
            hands: card.map(|card| card.hands.as_slice()).unwrap_or_default(),
            parts: letter.map(|letter| letter.parts.as_slice()).unwrap_or_default(),
            is_quiet: diary.is_quiet,
            place: (diary.played.len() + 1).min(cards),
            cards,
            is_over: diary.played.len() >= cards,
            fulfilled: calendar.fulfilled(|id| world.books.has_fulfilled(id)),
            goal: calendar.goal,
            left: &diary.left,
            full_days: FULL_DAYS,
            good_day: GOOD_DAY,
            guests: &world.content.airport.guests,
            is_works_evening: world.is_works_evening(),
        })
    }

    /// Who wants a contract that is on offer, and who would leave for it.
    #[func]
    fn offer(&self, contract: GString) -> VarDictionary {
        let (world, contract) = (self.world(), contract.to_string());
        let people = world.people_for(&contract).into_iter().map(|one| Person {
            id: &one.id,
            wish: &one.wish,
            flights: world.hours_for(&contract, &one.id),
        });
        let diary = world.books.diary.as_ref();
        to_dictionary(&Offer {
            people: people.collect(),
            leaving: world.farewells_for(&contract),
            letters: diary.map_or(1, |diary| diary.letters_of(&contract)),
            percent: diary.and_then(|diary| diary.percents.get(&contract).copied()),
            turn: diary.and_then(|diary| diary.turns.get(&contract).copied()),
            was_content: world.books.has_fulfilled(&contract),
        })
    }

    /// What signing this one would bring down tomorrow and the hall cannot take, `person` empty where only one
    /// asks.
    #[func]
    fn outlook(&self, contract: GString, person: GString) -> VarDictionary {
        to_dictionary(&self.world().outlook(&contract.to_string(), &person.to_string()))
    }

    /// The same for everybody who has signed for tomorrow, as the hall is now.
    #[func]
    fn outlook_now(&self) -> VarDictionary {
        to_dictionary(&self.world().outlook_now())
    }

    /// Everything that lies in the lost and found, or could: found or given back at any airport, or mentioned
    /// at this one.
    #[func]
    fn keepsakes(&self) -> Array<Variant> {
        let world = self.world();
        let flags = &world.books.memory.flags;
        let all = world.content.keepsakes.iter().map(|(id, keepsake)| Thing {
            id,
            airport: &keepsake.airport,
            card: &keepsake.card,
            is_heard: world.has_heard_of(keepsake),
            is_found: flags.contains(&keepsake::found(id)),
            is_returned: flags.contains(&keepsake::returned(id)),
            can_go: world.can_give_back(id),
            deed: &keepsake.deed,
        });
        all.map(|thing| to_variant(&thing)).collect()
    }

    /// The wishes of all who fly today and how far each of them is: see `sim::wish::Progress`.
    #[func]
    fn wishes(&self) -> Array<Variant> {
        let world = self.world();
        if world.time == sim::world::Time::Night {
            let wished = world.wishes_of_tomorrow();
            let all = wished.iter().zip(wished.progress(&world.bags, &world.flights));
            return all
                .map(|(watched, progress)| to_variant(&WishNow { wish: &watched.wish, progress }))
                .collect();
        }
        let all = world.wishes.iter().zip(world.wish_progress());
        all.map(|(watched, progress)| to_variant(&WishNow { wish: &watched.wish, progress }))
            .collect()
    }
}
