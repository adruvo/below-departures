//! A career by a calendar: every evening has its card, and what the player says to it holds.

use std::sync::Arc;

use serde_json::{Value, json};
use sim::content::Content;
use sim::evening::diary::Played;
use sim::flight::Flight;
use sim::grid::{Cell, Dir};
use sim::part::PartKind;
use sim::share::Shared;
use sim::wish::Wish;
use sim::world::{Time, World};
use sim::{Command, CommandError};

use crate::table::{at, content};

fn career(airport: &str) -> (Arc<Content>, World) {
    let content = Arc::new(content(airport));
    let world = World::career(Arc::clone(&content), 1);
    (content, world)
}

pub fn day(world: &mut World) {
    world.apply(Command::OpenDay).unwrap();
    while world.time == Time::Day {
        world.step();
    }
}

fn card(world: &World) -> String {
    let diary = world.books.diary.as_ref().unwrap();
    diary.tonight.as_ref().map(|played| played.card.clone()).unwrap_or_default()
}

/// The evening on which `card` is on the table, for somebody who has played those before it in the order of
/// the file.
pub fn evening_of(airport: &str, wanted: &str) -> (Arc<Content>, World) {
    let content = Arc::new(content(airport));
    let calendar = content.calendar.clone().unwrap();
    for seed in 0..400 {
        let hand = calendar.deal(seed);
        let later = calendar.reserve.iter().position(|card| card.id == wanted && seed > 200);
        let place = hand.iter().position(|dealt| dealt.card.id == wanted);
        let Some(place) = place.or(later.map(|_| hand.len())) else { continue };
        let world = World::career(Arc::clone(&content), seed);
        let mut file: Value = serde_json::from_str(&world.to_json()).unwrap();
        let played = hand[..place].iter().map(|dealt| Played {
            card: dealt.card.id.clone(),
            signed: dealt.letter.contracts.clone(),
            ..Played::default()
        });
        // What was never dealt comes after the last card, one a night.
        let before = calendar.reserve.iter().take(later.unwrap_or(0));
        let before = before.map(|card| Played { card: card.id.clone(), ..Played::default() });
        let played: Vec<Played> = played.chain(before).collect();
        // A bad day lies behind, and the player wants the news all the same.
        file["books"]["diary"] = json!({"played": played, "last_day": 10, "is_quiet": true});
        file["books"]["day"] = (place + 1).into();
        let mut world = World::from_json(Arc::clone(&content), &file.to_string()).unwrap();
        world.apply(Command::HearNews).unwrap();
        return (content, world);
    }
    panic!("{wanted} is never dealt");
}

/// People, finds and pieces hang on the card of the calendar. They come as well when somebody unexpected has
/// taken its place, or a story would lose its middle.
#[test]
fn whoever_takes_the_place_of_a_card_does_not_silence_it() {
    for (airport, guest) in [("alpine_halt", "lift_is_stuck"), ("meridian", "forty_cellos")] {
        let (content, world) = evening_of(airport, guest);
        let calendar = content.calendar.as_ref().unwrap();
        let diary = world.books.diary.as_ref().unwrap();
        let played = diary.tonight.as_ref().unwrap();
        let own = calendar.evenings.iter().find(|card| card.id == played.instead_of);
        let own = own.expect("it came for somebody");
        assert!(diary.has_seen(guest) && diary.has_seen(&own.id));
        assert!(own.letter.contracts.iter().all(|id| world.books.offers.contains(id)));
    }
}

#[test]
fn a_bad_day_brings_no_news_unless_somebody_asks() {
    let (_, mut world) = career("puddleton");
    assert_eq!(card(&world), "yellow_circle");
    assert!(world.books.offers.is_empty(), "the first contract is signed already");
    assert_eq!(world.apply(Command::HearNews), Err(CommandError::NotNow));
    day(&mut world);
    assert!(world.books.diary.as_ref().unwrap().is_quiet, "nothing led to the second gate");
    assert_eq!((card(&world).as_str(), world.books.offers.len()), ("", 0));
    assert_eq!(world.flights.active().count(), 2, "the same planes again");
    world.apply(Command::HearNews).unwrap();
    assert!(!card(&world).is_empty() && !world.books.offers.is_empty());
}

#[test]
fn an_answer_holds_and_a_no_comes_back_once() {
    let (content, mut world) = evening_of("puddleton", "miss_okoros_class");
    assert_eq!(world.books.offers, ["mail_run", "school_trip"]);
    assert_eq!(world.content.contract("school_trip").unwrap().wish, Some(Wish::Window {}));
    world.apply(Command::SignContract { contract: "school_trip".into() }).unwrap();
    assert_eq!(world.books.offers, ["mail_run"], "the other one still waits for an answer");
    let mut world = World::from_json(content, &world.to_json()).unwrap();
    world.apply(Command::Refuse { contract: "mail_run".into() }).unwrap();
    let again = Command::Refuse { contract: "mail_run".into() };
    assert_eq!(world.apply(again), Err(CommandError::NotOffered));
    assert!(world.books.has_signed("school_trip") && !world.books.has_signed("mail_run"));
    let mut asked = Vec::new();
    for _ in 0..4 {
        day(&mut world);
        if world.check(&Command::HearNews).is_ok() {
            world.apply(Command::HearNews).unwrap();
        }
        asked.push(world.books.offers.contains(&"mail_run".to_owned()));
        for contract in world.books.offers.clone() {
            world.apply(Command::Refuse { contract }).unwrap();
        }
    }
    assert_eq!(asked, [false, true, false, false]);
}

#[test]
fn one_of_two_people_gets_the_slot() {
    let (content, mut world) = evening_of("puddleton", "one_slot_two_people");
    let people = world.people_for("tea_time").iter().map(|one| one.id.clone()).collect::<Vec<_>>();
    assert_eq!(people, ["royal_teacup", "bruno"]);
    let sign =
        |person: &str| Command::SignFor { contract: "tea_time".into(), person: person.into() };
    assert_eq!(world.apply(sign("nobody")), Err(CommandError::NotOffered));
    world.apply(sign("bruno")).unwrap();
    let wish = |world: &World| world.content.contract("tea_time").unwrap().wish.clone();
    assert_eq!(wish(&world), Some(Wish::Together { percent: 90, seconds: 32 }));
    let opens = |world: &World| world.flights.get(world.content.flight_id("RT").unwrap()).open;
    assert_eq!(opens(&world), 94 * 20);
    day(&mut world);
    let again = World::from_json(content, &world.to_json()).unwrap();
    assert_eq!((wish(&again), opens(&again)), (wish(&world), 94 * 20), "tomorrow and after a save");
}

/// The slot of the crossroads is free again: the other one comes, and has another wish.
#[test]
fn the_other_one_asks_when_the_slot_is_free_again() {
    let (content, mut world) = evening_of("puddleton", "one_slot_two_people");
    let sign = Command::SignFor { contract: "tea_time".into(), person: "bruno".into() };
    world.apply(sign).unwrap();
    assert!(world.people_for("tea_time").is_empty(), "somebody has it");
    let mut file: Value = serde_json::from_str(&world.to_json()).unwrap();
    let signed = file["books"]["signed"].as_array_mut().unwrap();
    signed.retain(|signed| signed["contract"] != "tea_time");
    let world = World::from_json(content, &file.to_string()).unwrap();
    let people = world.people_for("tea_time").iter().map(|one| one.id.clone()).collect::<Vec<_>>();
    assert_eq!(people, ["royal_teacup"]);
}

/// No kind of wish comes twice within three evenings, but for the two at a crossroads.
fn assert_told_once(world: &World) {
    let told = &world.books.diary.as_ref().unwrap().told;
    for (index, (day, wish)) in told.iter().enumerate() {
        for (later, other) in &told[index + 1..] {
            assert!(!wish.is_like(other) || later - day >= 3, "{wish:?} on {day} and {later}");
        }
    }
}

#[test]
fn whoever_comes_back_wants_something_else() {
    let (_, mut world) = evening_of("puddleton", "miss_okoros_class");
    world.apply(Command::Refuse { contract: "school_trip".into() }).unwrap();
    let wish = |world: &World| world.content.contract("school_trip").unwrap().wish.clone();
    assert_eq!(wish(&world), Some(Wish::Window {}));
    for _ in 0..6 {
        day(&mut world);
        if world.check(&Command::HearNews).is_ok() {
            world.apply(Command::HearNews).unwrap();
        }
        if world.books.offers.contains(&"school_trip".to_owned()) {
            assert_eq!(world.books.diary.as_ref().unwrap().letters_of("school_trip"), 2);
            // Not the window again, and nothing that somebody else has just asked for.
            let now = wish(&world);
            assert!(now.is_none_or(|now| !now.is_like(&Wish::Window {})));
            assert_told_once(&world);
            return;
        }
    }
    panic!("the class never asked again");
}

#[test]
fn nobody_new_comes_while_nothing_moves() {
    let (_, mut world) = career("puddleton");
    let quiet = (0..8).map(|_| {
        day(&mut world);
        world.books.diary.as_ref().unwrap().is_quiet
    });
    let quiet: Vec<bool> = quiet.collect();
    assert_eq!(quiet, [true; 8], "nobody has built anything");
}

/// Without news there is still something small to decide, the next time something else.
#[test]
fn a_quiet_evening_asks_one_small_thing() {
    for (airport, first, second) in [
        ("puddleton", "quiet_puddleton_sign", "quiet_puddleton_lamp"),
        ("alpine_halt", "quiet_alpine_stove", "quiet_alpine_sledge"),
    ] {
        let (_, mut world) = career(airport);
        for asked in [first, second] {
            day(&mut world);
            assert!(world.books.diary.as_ref().unwrap().is_quiet);
            assert!(world.question(asked).is_some(), "{asked} is not asked");
        }
        assert!(world.question(first).is_none(), "{first} is asked twice");
    }
}

/// The town comes with its plans once. Before that nobody builds, and afterwards the money has a name.
#[test]
fn one_evening_is_for_the_building_works() {
    let (_, world) = evening_of("puddleton", "three_hours_early");
    let build = Command::Build { work: "used_tower".into() };
    let save = |work: &str| Command::SaveFor { work: Some(work.into()) };
    assert!(!world.is_works_evening());
    assert_eq!(world.check(&build), Err(CommandError::NotNow));
    assert_eq!(world.check(&save("used_tower")), Err(CommandError::NotNow));
    let (content, mut world) = evening_of("puddleton", "two_planes_one_minute");
    assert!(world.is_works_evening());
    world.books.diary.as_mut().unwrap().is_quiet = true;
    assert!(world.is_works_evening(), "a bad day is when it helps most");
    assert_eq!(world.check(&save("a_castle")), Err(CommandError::NothingThere));
    world.apply(save("used_tower")).unwrap();
    assert!(!world.is_works_evening());
    let mut world = World::from_json(content, &world.to_json()).unwrap();
    assert_eq!(world.books.saving.as_deref(), Some("used_tower"));
    world.books.money = 5000;
    world.apply(build).unwrap();
    assert_eq!(world.books.saving, None, "it stands");
}

#[test]
fn what_stands_behind_tape_stands_still_for_a_day() {
    let (_, mut world) = evening_of("alpine_halt", "red_tape");
    let place = |x, y| Command::Edit {
        remove: Vec::new(),
        place: vec![at(PartKind::Belt, x, y, Dir::East)],
    };
    assert_eq!(world.check(&place(19, 9)), Err(CommandError::Taped));
    assert_ne!(world.check(&place(18, 9)), Err(CommandError::Taped));
    assert!(world.layout.is_ground(Cell::new(19, 9)) && !world.layout.is_usable(Cell::new(19, 9)));
    day(&mut world);
    assert_ne!(world.check(&place(19, 9)), Err(CommandError::Taped), "it is gone the next evening");
}

#[test]
fn nothing_that_keeps_bags_stands_in_the_water_and_the_water_stays() {
    let (_, mut world) = evening_of("old_harbour", "high_water");
    world.books.money = 100_000;
    let one =
        |kind, x, y| Command::Edit { remove: Vec::new(), place: vec![at(kind, x, y, Dir::East)] };
    for _ in 0..2 {
        for kind in [PartKind::Store, PartKind::Tower] {
            assert_eq!(world.check(&one(kind, 20, 6)), Err(CommandError::Damp));
            assert_eq!(world.check(&one(kind, 4, 13)), Ok(()), "the platform is dry");
            assert_eq!(world.check(&one(kind, 13, 1010)), Ok(()), "upstairs it is dry");
        }
        assert_eq!(world.check(&one(PartKind::Belt, 20, 6)), Ok(()), "belts have feet");
        day(&mut world);
    }
    let (_, dry) = evening_of("old_harbour", "a_mr_smith");
    assert_eq!(dry.check(&one(PartKind::Store, 20, 6)), Ok(()));
}

#[test]
fn a_store_from_before_the_water_is_named_in_the_plan() {
    let (content, mut world) = evening_of("old_harbour", "a_mr_smith");
    world.books.money = 100_000;
    let store = Cell::new(20, 6);
    let place = vec![at(PartKind::Store, store.x, store.y, Dir::East)];
    world.apply(Command::Edit { remove: Vec::new(), place }).unwrap();
    assert!(!world.layout.is_still(store));
    let mut file: Value = serde_json::from_str(&world.to_json()).unwrap();
    let tonight = file["books"]["diary"]["tonight"].clone();
    file["books"]["diary"]["played"].as_array_mut().unwrap().push(tonight);
    file["books"]["diary"]["tonight"]["card"] = json!("high_water");
    let world = World::from_json(content, &file.to_string()).unwrap();
    assert!(world.layout.is_still(store), "it works no more, and it is not gone");
}

#[test]
fn belts_with_a_day_off_carry_nothing() {
    let (_, mut world) = evening_of("alpine_halt", "sunday");
    world.books.parts.insert(PartKind::ExpressBelt);
    let belt = Command::Edit {
        remove: Vec::new(),
        place: vec![at(PartKind::ExpressBelt, 15, 12, Dir::East)],
    };
    assert_eq!(world.check(&belt), Err(CommandError::DayOff));
}

#[test]
fn guests_come_for_one_day_and_no_flight_changes_its_number() {
    let (content, mut world) = evening_of("puddleton", "twins");
    let guests = ["TI", "TA"].map(|code| content.flight_id(code).unwrap());
    let fly = |world: &World| guests.map(|id| world.flights.get(id).active);
    assert_eq!(fly(&world), [true, true]);
    assert_eq!(world.flights.get(guests[0]).arrivals.len(), 60);
    day(&mut world);
    assert_eq!(fly(&world), [false, false]);
}

/// Whoever visits sees the airport of this evening, with its hours, its guests and its tape. Only stories stay
/// at home, so the one bag with the ribbon does not fly there.
#[test]
fn a_guest_gets_the_same_evening() {
    for (airport, card) in [("puddleton", "twins"), ("alpine_halt", "red_tape")] {
        let (content, world) = evening_of(airport, card);
        let code = world.share().encode();
        let guest = World::visit(content, Shared::decode(&code).unwrap(), 9).unwrap();
        let flights = |world: &World| -> Vec<_> {
            let flights = world.flights.list.iter();
            let bags = |flight: &Flight| {
                flight
                    .arrivals
                    .iter()
                    .filter(|bag| !bag.marked)
                    .map(|bag| bag.tick)
                    .collect::<Vec<_>>()
            };
            flights.map(|flight| (flight.active, flight.open, bags(flight))).collect()
        };
        for (flight, (there, here)) in flights(&guest).into_iter().zip(flights(&world)).enumerate()
        {
            assert_eq!(there, here, "{airport}: flight {flight}");
        }
        assert_eq!(guest.content.airport.tape, world.content.airport.tape);
        assert_eq!(guest.share().encode(), code, "a guest hands the same code on");
    }
}

/// A career that was begun before there were calendars goes on as it was: three letters an evening, and the
/// goal it knows.
#[test]
fn an_old_career_keeps_its_evenings() {
    let content = Arc::new(content("puddleton"));
    let mut world = World::new(Arc::clone(&content), 3);
    assert!(world.books.diary.is_none());
    day(&mut world);
    assert_eq!(world.books.offers.len(), 3);
    let mut old: Value = serde_json::from_str(&world.to_json()).unwrap();
    old["revision"] = 1.into();
    let names = old["names"]["flights"].as_array_mut().unwrap();
    names.retain(|code| code != "TI" && code != "TA");
    let new = World::from_json(content, &old.to_string()).unwrap();
    assert_eq!(new.books, world.books);
    assert_eq!(new.settled, None, "nothing had to be paid back");
    assert_eq!(new.content.airport.goal, 8);
}
