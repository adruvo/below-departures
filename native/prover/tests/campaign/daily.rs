//! The schedule of the day is made from a date, so nobody looks at it before the players do. The bot
//! plays some weeks of them.

use std::thread;

use prover::bot::{self, Mind};
use sim::report::Report;
use sim::scenario::{daily, judge};
use sim::world::World;

use crate::content;

const AIRPORTS: [&str; 8] = [
    "puddleton",
    "alpine_halt",
    "costa_mirage",
    "old_harbour",
    "fogmoor",
    "dune_gate",
    "aurora_north",
    "meridian",
];
/// Some day in 2027, and three rounds from there.
const FIRST: u32 = 20_832;
const DAYS: u32 = 24;

struct Played {
    airport: String,
    /// In the till in the morning, and in the evening with a machine and without one.
    purse: u32,
    till: u32,
    idle: u32,
    report: Report,
}

fn play(date: u32) -> Played {
    let ids = AIRPORTS.map(String::from);
    let airport = daily::airport_of(date, &ids).expect("there are airports");
    let content = content(airport);
    let mut idle = World::daily(&content, date);
    bot::run_day(&mut idle);
    let mut world = World::daily(&content, date);
    let purse = world.books.money;
    bot::prepare(&mut world, None, Mind::Open);
    bot::run_day(&mut world);
    // Others take this score only when they can play it again.
    assert_eq!(judge(&content, "daily", date.into(), &world.plan()), Some(vec![world.books.money]));
    let report = world.report().expect("the day is over").clone();
    let (till, idle) = (world.books.money, idle.books.money);
    Played { airport: airport.clone(), purse, till, idle, report }
}

#[test]
fn every_schedule_can_be_played_and_work_beats_an_empty_hall() {
    let days: Vec<_> = thread::scope(|scope| {
        let days: Vec<_> =
            (FIRST..FIRST + DAYS).map(|date| scope.spawn(move || (date, play(date)))).collect();
        days.into_iter().map(|day| day.join().expect("the bot plays on")).collect()
    });
    for (date, Played { airport, purse, till, idle, report }) in days {
        let met = report.contracts.iter().filter(|contract| contract.met).count();
        let told = format!(
            "{date} {airport}: {} of {} bags, {met} of {} contracts, purse {purse}, till {till}, idle {idle}",
            report.delivered,
            report.planned,
            report.contracts.len()
        );
        println!("{told}");
        assert!(report.delivered * 10 >= report.planned * 7, "seven bags in ten: {told}");
        assert!(till > 2 * idle, "work pays: {told}");
    }
}
