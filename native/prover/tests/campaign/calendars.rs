//! The calendars of `content/evenings` can be won, whoever gets the slot at the crossroads, and the day of the
//! goal carries what the table of docs/depth.md was measured with.

use std::path::Path;
use std::thread;

use prover::bot::Mind;
use prover::calendar::{self, Career};
use sim::evening::Calendar;

use crate::content;

/// Days until a career counts as lost: seven evenings, and as many bad days.
const MOST: usize = 14;
const SEEDS: [u64; 2] = [1, 3];

fn careers(airport: &str) -> (Calendar, Vec<Career>) {
    let path = format!("../../content/evenings/{airport}.json");
    let path = Path::new(env!("CARGO_MANIFEST_DIR")).join(path);
    let text = std::fs::read_to_string(path).expect("the calendar is there");
    let there = content(airport);
    let calendar = Calendar::read(&text, &there).expect("the calendar is valid");
    let careers = thread::scope(|scope| {
        let careers: Vec<_> = SEEDS
            .into_iter()
            .flat_map(|seed| [(seed, 0), (seed, 1)])
            .map(|(seed, choice)| {
                let (calendar, there) = (&calendar, &there);
                scope.spawn(move || calendar::play(calendar, there, seed, choice, Mind::Open, MOST))
            })
            .collect();
        careers.into_iter().map(|career| career.join().expect("the bot plays on")).collect()
    });
    (calendar, careers)
}

fn is_won(airport: &str) {
    let (calendar, careers) = careers(airport);
    let finale = calendar.evenings.last().map(|evening| evening.id.clone());
    for career in careers {
        assert!(career.is_won, "{airport}: {:?} after {MOST} days", career.fulfilled);
        let mut loads = career.days.iter().map(|day| day.report.planned * 100 / calendar.load);
        assert!(
            loads.clone().all(|load| load <= 105),
            "{airport}: {:?}",
            loads.collect::<Vec<_>>()
        );
        let last = career.days.iter().position(|day| day.card == finale).expect("it was dealt");
        let load = loads.nth(last).expect("that day was played");
        assert!(load >= 95, "{airport}: {load}% on the day of the finale");
    }
}

#[test]
fn puddleton_can_be_won() {
    is_won("puddleton");
}

#[test]
fn alpine_halt_can_be_won() {
    is_won("alpine_halt");
}
