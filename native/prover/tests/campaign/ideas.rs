//! No machine wins everywhere: the promises of docs/depth.md.

use std::thread;

use prover::bot::{self, Career, Mind};
use prover::machine::Idea;

use crate::content;

/// Gold in the three medals.
const ALL_GOLD: [u8; 3] = [3; 3];

struct Race {
    airport: &'static str,
    seed: u64,
    idea: Idea,
    days: u32,
    /// How many days more it is played after the goal.
    more: u32,
}

/// Plays all careers next to each other.
fn run(races: Vec<Race>) -> Vec<(Race, Career)> {
    thread::scope(|scope| {
        let careers: Vec<_> = races
            .into_iter()
            .map(|race| {
                scope.spawn(move || {
                    let mind = Mind::Only(race.idea);
                    let mut career =
                        bot::play(content(race.airport), race.seed, None, mind, race.days);
                    bot::play_on(&mut career, mind, race.more);
                    (race, career)
                })
            })
            .collect();
        careers.into_iter().map(|career| career.join().expect("the bot plays on")).collect()
    })
}

fn tell(race: &Race, career: &Career) -> String {
    let books = &career.world.books;
    format!(
        "{} seed {} with {:?}: day {}, finished {}, {} contracts, medals {:?}, open {} minutes",
        race.airport,
        race.seed,
        race.idea,
        career.reports.len(),
        books.finished,
        books.signed.len(),
        books.medals,
        career.open_ticks / 1200,
    )
}

#[test]
fn racks_at_the_gates_alone_do_not_win_the_second_half() {
    let airports = [("fogmoor", 18), ("dune_gate", 20), ("aurora_north", 20), ("meridian", 24)];
    let races = airports.into_iter().flat_map(|(airport, days)| {
        [1, 2].map(|seed| Race { airport, seed, idea: Idea::Comb, days, more: 0 })
    });
    for (race, career) in run(races.collect()) {
        println!("{}", tell(&race, &career));
        assert!(!career.world.books.finished, "{}", tell(&race, &career));
    }
}

#[test]
fn racks_at_the_gates_alone_do_not_win_all_gold_medals() {
    let races = ["alpine_halt", "costa_mirage", "old_harbour"].into_iter().flat_map(|airport| {
        [1, 2].map(|seed| Race { airport, seed, idea: Idea::Comb, days: 16, more: 5 })
    });
    for (race, career) in run(races.collect()) {
        println!("{}", tell(&race, &career));
        assert!(career.world.books.medals != ALL_GOLD, "{}", tell(&race, &career));
    }
}

#[test]
fn two_other_machines_win_from_the_third_airport_on() {
    let airports = [
        ("costa_mirage", 18),
        ("old_harbour", 18),
        ("fogmoor", 18),
        ("dune_gate", 18),
        ("aurora_north", 18),
        ("meridian", 26),
    ];
    let races = airports.into_iter().flat_map(|(airport, days)| {
        [Idea::Trunk, Idea::Loop].map(|idea| Race { airport, seed: 1, idea, days, more: 0 })
    });
    for (race, career) in run(races.collect()) {
        println!("{}", tell(&race, &career));
        assert!(career.world.books.finished, "{}", tell(&race, &career));
    }
}
