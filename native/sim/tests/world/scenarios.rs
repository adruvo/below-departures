//! Ways to play besides a career: the schedule of the day, and what can be written as data.

use std::collections::BTreeSet;
use std::path::Path;

use sim::books::Gift;
use sim::content::Content;
use sim::content::index::Index;
use sim::grid::{Cell, Dir};
use sim::part::{Config, PartKind, PartSpec};
use sim::rule::Rule;
use sim::scenario::judge;
use sim::world::World;
use sim::{Command, CommandError};

use crate::table::{content, read};

const ALL: [&str; 8] = [
    "puddleton",
    "alpine_halt",
    "costa_mirage",
    "old_harbour",
    "fogmoor",
    "dune_gate",
    "aurora_north",
    "meridian",
];

/// What the plan of a day has earned, if somebody can have played it.
fn till_of(content: &Content, date: u32, plan: &[u8]) -> Option<u32> {
    judge(content, "daily", date.into(), plan).map(|scores| scores[0])
}

#[test]
fn a_date_gives_everybody_the_same_day() {
    let content = content("costa_mirage");
    let (one, two) = (World::daily(&content, 20_000), World::daily(&content, 20_000));
    assert_eq!(one.to_json(), two.to_json());
    assert_ne!(one.to_json(), World::daily(&content, 20_001).to_json());
}

#[test]
fn every_airport_has_a_valid_schedule_for_every_day() {
    for airport in ALL {
        let content = content(airport);
        for date in 20_000..20_060 {
            let day = content.dealt("daily", date.into()).unwrap();
            assert_eq!(day.check(), Vec::<String>::new(), "{airport} {date}");
            assert!((6..=9).contains(&day.airport.contracts.len()));
            let world = World::daily(&content, date);
            assert!(world.flights.active().count() >= 6, "{airport} {date}");
            assert!(world.books.offers.is_empty());
        }
    }
}

#[test]
fn every_place_comes_once_in_a_round() {
    let index = Index::read(&read("index.json")).unwrap();
    for round in 2500..2520 {
        let days = (0..8).filter_map(|day| index.airport_of(round * 8 + day));
        assert_eq!(days.collect::<BTreeSet<_>>().len(), 8);
    }
}

/// A ninth airport comes into the schedule on one day, and no day before it changes.
#[test]
fn a_new_airport_changes_no_day_that_was() {
    let text = read("index.json");
    let old = Index::read(&text).unwrap();
    let mut file: serde_json::Value = serde_json::from_str(&text).unwrap();
    let mut pool = file["daily"][0].clone();
    file["airports"].as_array_mut().unwrap().insert(
        3,
        serde_json::json!({"id": "moon", "needs": ["puddleton"], "achievement": "ACH_MOON"}),
    );
    pool["from"] = 21_003.into();
    pool["airports"].as_array_mut().unwrap().push("moon".into());
    file["daily"].as_array_mut().unwrap().push(pool);
    let new = Index::read(&file.to_string()).unwrap();
    assert!((20_000..21_003).all(|date| new.airport_of(date) == old.airport_of(date)));
    let first: BTreeSet<_> = (0..9).filter_map(|day| new.airport_of(21_003 + day)).collect();
    assert_eq!(first.len(), 9);
    for wrong in [
        text.replacen(r#""from": 0"#, r#""from": 5"#, 1),
        text.replacen(r#""needs": []"#, r#""needs": ["meridian"]"#, 1),
        text.replacen(r#""needs": ["puddleton"]"#, r#""needs": ["atlantis"]"#, 1),
        text.replacen(r#""airports": ["puddleton""#, r#""airports": ["atlantis""#, 1),
    ] {
        assert!(wrong != text && Index::read(&wrong).is_err());
    }
}

/// A step of a story at an airport nobody knows would never be seen.
#[test]
fn every_step_of_a_story_has_an_airport() {
    let index = Index::read(&read("index.json")).unwrap();
    let stories: serde_json::Value = serde_json::from_str(&read("stories.json")).unwrap();
    for (story, steps) in stories.as_object().unwrap() {
        for (step, value) in steps.as_object().unwrap() {
            let is_known = index.airports.iter().any(|entry| value["airport"] == entry.id);
            assert!(is_known, "{story} {step}");
        }
    }
}

/// A day somebody played: a belt, a look at the clock, and a belt less at noon.
fn played_day(content: &Content, date: u32) -> World {
    let mut world = World::daily(content, date);
    let belt = |x| PartSpec::new(PartKind::Belt, Cell::new(x, 6), Dir::East);
    let place = vec![belt(6), belt(7)];
    world.apply(Command::Edit { remove: Vec::new(), place }).unwrap();
    world.apply(Command::OpenDay).unwrap();
    world.run_until(world.clock + 500);
    world.apply(Command::Edit { remove: vec![Cell::new(7, 6)], place: Vec::new() }).unwrap();
    world.run_until(u32::MAX);
    world
}

#[test]
fn a_score_counts_when_its_plan_earns_it() {
    let content = content("puddleton");
    let world = played_day(&content, 20_000);
    let plan = world.plan();
    assert_eq!(till_of(&content, 20_000, &plan), Some(world.books.money));
    assert_eq!(till_of(&content, 20_001, &plan), None, "the plan of another day");
    let elsewhere = crate::table::content("alpine_halt");
    assert_eq!(till_of(&elsewhere, 20_000, &plan), None, "the plan of another airport");
    assert_eq!(till_of(&content, 20_000, &plan[..plan.len() / 2]), None, "half a plan");
    assert_eq!(till_of(&content, 20_000, &[]), None, "no plan");
    let asleep = World::daily(&content, 20_000);
    assert_eq!(till_of(&content, 20_000, &asleep.plan()), None, "nobody opened");
}

#[test]
fn nothing_can_be_ordered_after_the_evening() {
    let mut world = played_day(&content("puddleton"), 20_000);
    let sell = Command::Edit { remove: vec![Cell::new(6, 6)], place: Vec::new() };
    assert_eq!(world.apply(sell), Err(CommandError::NotNow));
    assert_eq!(world.apply(Command::OpenDay), Err(CommandError::NotNow));
}

#[test]
fn nobody_sells_the_machine_before_the_till_is_counted() {
    let content = content("puddleton");
    let mut world = World::daily(&content, 20_000);
    let belt = PartSpec::new(PartKind::Belt, Cell::new(6, 6), Dir::East);
    let remove = vec![belt.cell];
    world.apply(Command::Edit { remove: Vec::new(), place: vec![belt] }).unwrap();
    assert!(world.price(&remove, &[]) < 0);
    world.apply(Command::OpenDay).unwrap();
    assert_eq!(world.price(&remove, &[]), 0);
}

/// Building works stand for years, so nobody has them for one day.
#[test]
fn nobody_takes_a_gift_or_builds_for_one_day() {
    for airport in ALL {
        let content = content(airport);
        let mut world = World::daily(&content, 20_000);
        let works = content.airport.works.iter().map(|work| work.id.clone());
        let gifts = [Gift::Work, Gift::Stamp, Gift::Land].map(|gift| Command::Take { gift });
        for order in gifts.into_iter().chain(works.map(|work| Command::Build { work })) {
            assert_eq!(world.apply(order.clone()), Err(CommandError::NotHere), "{order:?}");
        }
    }
}

/// Some kilobytes from a stranger may not keep the others waiting.
#[test]
fn a_plan_that_only_wastes_time_is_put_aside() {
    let content = content("meridian");
    let mut world = World::daily(&content, 20_900);
    let everywhere = (0..90).flat_map(|y| (0..120).map(move |x| Cell::new(x, y)));
    let belts = everywhere.map(|cell| PartSpec::new(PartKind::Belt, cell, Dir::East));
    let can_stand = |one: &PartSpec| world.check_edit(&[], std::slice::from_ref(one)).is_ok();
    let place = belts.filter(can_stand).take(1200).collect();
    world.apply(Command::Edit { remove: Vec::new(), place }).unwrap();
    let mut honest = world.clone();
    honest.apply(Command::OpenDay).unwrap();
    honest.run_until(u32::MAX);
    assert_eq!(till_of(&content, 20_900, &honest.plan()), Some(honest.books.money));
    for _ in 0..1000 {
        world.apply(Command::Undo).unwrap();
        world.apply(Command::Redo).unwrap();
    }
    world.apply(Command::OpenDay).unwrap();
    world.run_until(u32::MAX);
    assert_eq!(till_of(&content, 20_900, &world.plan()), None);
}

#[test]
fn a_plan_from_another_version_of_the_game_proves_nothing() {
    let old = content("puddleton");
    let plan = played_day(&old, 20_000).plan();
    let now =
        Content::read("puddleton", |path| read(path).replace("\"reward\": 150", "\"reward\": 151"));
    let now = now.unwrap();
    assert_ne!(old.edition(), now.edition());
    assert_eq!(till_of(&now, 20_000, &plan), None);
}

/// Boards and stops as they can be written later, without a line in the rules.
fn fixture(path: &str) -> String {
    let own = Path::new(env!("CARGO_MANIFEST_DIR")).join("tests/fixtures").join(path);
    std::fs::read_to_string(own).unwrap_or_else(|_| read(path))
}

/// A board of the Model Room: two bags, two gates, one diverter, and three numbers in the end.
#[test]
fn a_board_is_an_airport_file_and_a_scenario() {
    let content = Content::read("short_belts", fixture).unwrap();
    let mut world = World::played(&content, "board", 0).unwrap();
    let belts = |cells: &[(i16, i16)], dir| {
        let belt = |(x, y): &(i16, i16)| PartSpec::new(PartKind::Belt, Cell::new(*x, *y), dir);
        cells.iter().map(belt).collect::<Vec<_>>()
    };
    let mut place = belts(&[(1, 3), (2, 3), (5, 3), (6, 3)], Dir::East);
    place.extend(belts(&[(4, 2), (4, 1), (7, 3), (7, 2), (7, 1)], Dir::North));
    place.push(PartSpec::new(PartKind::Reader, Cell::new(3, 3), Dir::East));
    let mut diverter = PartSpec::new(PartKind::Diverter, Cell::new(4, 3), Dir::East);
    diverter.mirror = true;
    diverter.config = Config::Rule(Rule::flights(vec![0]));
    let second = PartSpec { cell: Cell::new(6, 5), ..diverter.clone() };
    place.push(diverter);
    world.apply(Command::Edit { remove: Vec::new(), place }).unwrap();
    let second = Command::Edit { remove: Vec::new(), place: vec![second] };
    assert_eq!(world.apply(second), Err(CommandError::OnlyOne));
    assert_eq!(world.apply(Command::AskForHelp), Err(CommandError::NotHere));
    world.apply(Command::OpenDay).unwrap();
    world.run_until(u32::MAX);
    assert!(world.report().unwrap().goal_reached, "{:?}", world.report());
    let parts = |kind| content.part(kind).cost;
    let price = 9 * parts(PartKind::Belt) + parts(PartKind::Reader) + parts(PartKind::Diverter);
    let [paid, room, time] = world.scores()[..] else { panic!("three numbers") };
    assert_eq!((paid, room), (price, 11));
    assert!((60..800).contains(&time), "{time} ticks");
    assert_eq!(judge(&content, "board", 0, &world.plan()), Some(vec![paid, room, time]));
    assert_eq!(world.apply(Command::OpenDay), Err(CommandError::NotNow), "it is one day");
}

/// Monday of a Relief Week: a piece of a known airport, what is in the van, and half a floor less,
/// which is a quirk.
#[test]
fn a_stop_and_its_quirk_are_changes_of_an_airport() {
    let content = Content::read("puddleton", fixture).unwrap();
    let world = World::played(&content, "relief_monday", 7).unwrap();
    assert_eq!(world.flights.active().count(), 3);
    let belt = |kind, x, y| vec![PartSpec::new(kind, Cell::new(x, y), Dir::East)];
    assert_eq!(world.price(&[], &belt(PartKind::Belt, 4, 4)), 0);
    assert!(world.price(&[], &belt(PartKind::FastBelt, 4, 4)) > 0);
    let check = |place| world.check(&Command::Edit { remove: Vec::new(), place });
    assert_eq!(check(belt(PartKind::Belt, 4, 14)), Err(CommandError::Pillar));
    assert_eq!(check(belt(PartKind::Store, 4, 4)), Err(CommandError::OnlyOne));
    assert_eq!(world.scores(), [0]);
}
