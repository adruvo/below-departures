//! After the goal: the airport that never closes, and the schedule of the day.

use std::sync::Arc;

use sim::campaign::Mode;
use sim::content::Content;
use sim::daily;
use sim::endless::GOOD;
use sim::grid::{Cell, Dir};
use sim::part::{PartKind, PartSpec};
use sim::world::World;
use sim::{Command, CommandError};

use crate::table::{Table, bare, content};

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

fn planned(world: &World) -> usize {
    world.flights.active().map(|(_, flight)| flight.arrivals.len()).sum()
}

#[test]
fn a_finished_airport_grows_after_good_days_and_shrinks_after_bad_ones() {
    let mut content = bare();
    content.airport.goal = 1;
    content.airport.contracts[0].flights.truncate(1);
    let mut table = Table::new(content);
    assert_eq!(table.world.check(&Command::StayOpen), Err(CommandError::NotNow));
    table.belts(PartKind::Belt, &[(1, 5), (8, 5), (8, 1)]);
    table.world.books.finished = true;
    table.world.apply(Command::StayOpen).unwrap();
    assert_eq!(table.world.check(&Command::StayOpen), Err(CommandError::NothingThere));
    let first = planned(&table.world);

    table.open();
    table.run_day();
    let report = table.world.report().unwrap().clone();
    assert!(report.on_time >= GOOD, "{report:?}");
    assert_eq!((table.world.books.growth, table.world.books.record), (5, report.delivered));
    assert!(planned(&table.world) > first);
    assert!(report.medals != [0; 3]);

    // A save of such a night holds the same bags for tomorrow.
    let again = World::from_json(Arc::clone(&table.world.content), &table.world.to_json()).unwrap();
    assert_eq!(planned(&again), planned(&table.world));

    table.open();
    table.run_day();
    assert_eq!(table.world.report().unwrap().medals, [0; 3]);
    assert_eq!(table.world.books.growth, 10);

    let record = table.world.books.record;
    let remove = vec![Cell::new(8, 5)];
    table.world.apply(Command::Edit { remove, place: Vec::new() }).unwrap();
    table.open();
    table.run_day();
    assert_eq!((table.world.books.growth, table.world.books.record), (5, record));
}

#[test]
fn a_date_gives_everybody_the_same_day() {
    let content = content("costa_mirage");
    let (one, two) = (World::daily(&content, 20_000), World::daily(&content, 20_000));
    assert_eq!(one.to_json(), two.to_json());
    assert_eq!(one.books.mode, Mode::Daily { date: 20_000 });
    assert_ne!(one.to_json(), World::daily(&content, 20_001).to_json());
}

#[test]
fn every_airport_has_a_valid_schedule_for_every_day() {
    for airport in ALL {
        let content = content(airport);
        for date in 20_000..20_060 {
            let day = daily::schedule(&content, date);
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
    let ids: Vec<String> = ALL.map(String::from).to_vec();
    for round in 2500..2520 {
        let mut seen: Vec<&String> =
            (0..8).filter_map(|day| daily::airport_of(round * 8 + day, &ids)).collect();
        seen.sort();
        seen.dedup();
        assert_eq!(seen.len(), 8);
    }
    assert_eq!(daily::airport_of(3, &[]), None);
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
    let plan = world.plan_of_day();
    assert_eq!(daily::judge(&content, 20_000, &plan), Some(world.books.money));
    assert_eq!(daily::judge(&content, 20_001, &plan), None, "the plan of another day");
    let elsewhere = crate::table::content("alpine_halt");
    assert_eq!(daily::judge(&elsewhere, 20_000, &plan), None, "the plan of another airport");
    assert_eq!(daily::judge(&content, 20_000, &plan[..plan.len() / 2]), None, "half a plan");
    assert_eq!(daily::judge(&content, 20_000, &[]), None, "no plan");
    let asleep = World::daily(&content, 20_000);
    assert_eq!(daily::judge(&content, 20_000, &asleep.plan_of_day()), None, "nobody opened");
}

#[test]
fn nothing_ordered_after_the_evening_adds_to_a_score() {
    let content = content("puddleton");
    let mut world = played_day(&content, 20_000);
    world.apply(Command::Edit { remove: vec![Cell::new(6, 6)], place: Vec::new() }).unwrap();
    assert_eq!(daily::judge(&content, 20_000, &world.plan_of_day()), None);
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
