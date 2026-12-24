//! Plays an airport by its calendar: every evening has its letter, airlines leave when the room is
//! needed, and after a bad day the same timetable comes again.

use std::collections::BTreeSet;
use std::sync::Arc;

use sim::content::Content;
use sim::evening::Calendar;
use sim::evening::check::bags_of;
use sim::evening::diary::{Diary, Flying, Night, Played, Tonight};
use sim::incident::Troubles;
use sim::report::Report;
use sim::world::World;

use crate::bot::{self, Mind};

/// One day of such a career.
#[derive(Clone, Debug)]
pub struct Day {
    /// The card of the evening before, `None` when it was quiet.
    pub card: Option<String>,
    pub coming: Vec<String>,
    pub left: Vec<String>,
    pub report: Report,
    pub money: u32,
}

#[derive(Clone, Debug)]
pub struct Career {
    pub world: World,
    pub days: Vec<Day>,
    /// Contracts that were on target once.
    pub fulfilled: BTreeSet<String>,
    pub is_won: bool,
}

/// Plays until the goal is reached after the last card or `most` days are over. `choice` says which of the
/// two at a crossroads gets the slot, 0 or 1.
pub fn play(
    calendar: &Calendar,
    airport: &Content,
    seed: u64,
    choice: usize,
    mind: Mind,
    most: usize,
) -> Career {
    let hand = calendar.deal(seed);
    let person = |evening: &sim::evening::Evening| evening.letter.people.get(choice).cloned();
    let mut content = calendar.content(airport, |evening| {
        evening.letter.people.get(choice).map(|person| person.id.as_str())
    });
    // What goes wrong is written on the cards.
    content.airport.troubles = None;
    let mut world = World::new(Arc::new(content.clone()), seed);
    let mut diary = Diary::default();
    let mut career = Career {
        world: world.clone(),
        days: Vec::new(),
        fulfilled: BTreeSet::new(),
        is_won: false,
    };
    while career.days.len() < most && !career.is_won {
        let place = diary.played.len();
        let (dealt, asks) = match diary.tonight(&hand, false) {
            Tonight::Card { dealt, asks } => (Some(dealt), asks),
            Tonight::Done { asks } => (None, asks),
            Tonight::Quiet => (None, Vec::new()),
        };
        let mut tonight = content.clone();
        let mut guests = 0;
        if let Some(dealt) = &dealt {
            tonight.airport.flights.extend(dealt.card.guests.iter().cloned());
            dealt.card.day.write_into(&mut tonight);
            tonight.airport.troubles = troubles(&dealt.card.incidents, world.books.day);
            guests = dealt.card.guests.iter().map(|flight| flight.all_bags()).sum();
        }
        let ask = |id: &&'_ str| {
            let contract = content.contract(id)?.id.as_str();
            Some(Flying { contract, bags: bags_of(&content, contract), fulfilled: false })
        };
        let asks: Vec<Flying> = asks.iter().filter_map(ask).collect();
        // The contracts of the first letter are signed when the airport opens.
        let night = if place == 0 && dealt.is_some() {
            Night { coming: asks.iter().map(|one| one.contract).collect(), ..Night::default() }
        } else {
            calendar.night(place, &flying(&world, &content), guests, &asks)
        };
        let is_new = |id: &&&str| !world.books.has_signed(id);
        let new: Vec<&str> = night.coming.iter().filter(is_new).copied().collect();
        let parts = dealt.map_or(&[][..], |dealt| &dealt.letter.parts);
        if dealt.is_some() || !career.days.is_empty() {
            let turned = world.turn_to(Arc::new(tonight), &night.leaving, &new, parts);
            world = turned.expect("a night like any other");
        }
        diary.answer(&night, &[]);
        if let Some(dealt) = &dealt {
            diary.played.push(Played {
                card: dealt.card.id.clone(),
                signed: owned(&night.coming),
                refused: Vec::new(),
                person: person(dealt.card).map(|person| person.id),
            });
        }
        bot::settle_in(&mut world, mind);
        bot::run_day(&mut world);
        let Some(report) = world.report().cloned() else { break };
        let met = report.contracts.iter().filter(|contract| contract.met);
        career.fulfilled.extend(met.map(|contract| contract.contract.clone()));
        let has_left = report.contracts.iter().map(|contract| contract.contract.as_str());
        let has_left = has_left.filter(|id| !world.books.has_signed(id));
        let (friends, let_down): (Vec<&str>, Vec<&str>) =
            has_left.partition(|id| world.books.has_fulfilled(id));
        diary.let_down(&let_down);
        diary.friends.extend(owned(&friends));
        diary.last_day = Some(report.delivered * 100 / report.planned.max(1));
        career.days.push(Day {
            card: dealt.map(|dealt| dealt.card.id.clone()),
            coming: owned(&night.coming),
            left: owned(&night.leaving),
            report,
            money: world.books.money,
        });
        let is_last = diary.played.len() == hand.len();
        career.is_won = is_last && career.fulfilled.len() >= calendar.goal();
    }
    career.world = world;
    career
}

fn owned(ids: &[&str]) -> Vec<String> {
    ids.iter().map(|id| (*id).to_owned()).collect()
}

fn flying<'a>(world: &World, content: &'a Content) -> Vec<Flying<'a>> {
    let signed = world.books.signed.iter();
    let one = |signed: &sim::books::Signed| {
        let contract = content.contract(&signed.contract)?.id.as_str();
        Some(Flying { contract, bags: bags_of(content, contract), fulfilled: signed.stamped })
    };
    signed.filter_map(one).collect()
}

fn troubles(incidents: &[String], day: u32) -> Option<Troubles> {
    let kinds = incidents.to_vec();
    (!kinds.is_empty()).then_some(Troubles { from_day: day, every: 1000, kinds })
}
