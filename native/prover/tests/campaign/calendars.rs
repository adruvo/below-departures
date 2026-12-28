//! The calendars of `content/evenings` can be won, whoever gets the slot at the crossroads, and the day of the
//! goal carries what the table of docs/depth.md was measured with.

use std::sync::Arc;
use std::thread;

use prover::bot::{self, Mind};
use prover::calendar::{self, Career};
use prover::clumsy;
use sim::evening::Calendar;
use sim::evening::diary::GOOD_DAY;
use sim::world::World;

use crate::content;

/// Days until a career counts as lost: seven evenings, and as many bad days.
const MOST: usize = 14;
const SEEDS: [u64; 2] = [1, 3];

fn careers(airport: &str) -> (Arc<Calendar>, Vec<Career>) {
    let there = content(airport);
    let calendar = there.calendar.clone().expect("it has a calendar");
    let careers = thread::scope(|scope| {
        let careers: Vec<_> = SEEDS
            .into_iter()
            .flat_map(|seed| [(seed, 0), (seed, 1)])
            .map(|(seed, choice)| {
                let there = Arc::clone(&there);
                scope.spawn(move || calendar::play(there, seed, choice, Mind::Open, MOST))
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

#[test]
fn aurora_north_can_be_won() {
    is_won("aurora_north");
}

/// Percent of the fuse that is needed at once on an evening in the middle.
const WARM: u32 = 70;

/// Power is the puzzle of Aurora North, so nobody plays past it: from the second evening on the fuse is nearly full.
#[test]
fn the_fuse_of_aurora_north_counts_every_evening() {
    let (_, careers) = careers("aurora_north");
    let peaks = careers.iter().flat_map(|career| career.days.iter().skip(1));
    let mut peaks: Vec<u32> = peaks.map(|day| day.power.0).collect();
    peaks.sort_unstable();
    println!("percent of the fuse: {peaks:?}");
    assert!(peaks[peaks.len() / 2] >= WARM, "{peaks:?}");
}

/// Somebody signs everything and builds nothing, or says no to everybody, for so many days.
const LOST_DAYS: usize = 6;
/// Then somebody who can do it takes over.
const LONG: usize = 26;

/// No mistake is the end of a career: whoever left asks again, whoever got a no asks again, and there is money for
/// a new start.
#[test]
fn nobody_gets_stuck_after_a_bad_week() {
    let start = |airport: &str, signs: bool| {
        let mut world = World::career(content(airport), 2);
        for _ in 0..LOST_DAYS {
            if signs {
                calendar::sign_all(&mut world, 0);
            }
            bot::run_day(&mut world);
        }
        let career = calendar::play_from(world, 0, Mind::Open, LONG);
        let days = career.days.len();
        println!("{airport}, signs {signs}: won {} after {days} more days", career.is_won);
        career
            .is_won
            .then_some(())
            .ok_or(format!("{airport}, signs {signs}: {:?}", career.fulfilled))
    };
    let ways =
        [("puddleton", true), ("puddleton", false), ("alpine_halt", true), ("alpine_halt", false)];
    let stuck: Vec<String> = thread::scope(|scope| {
        let ways = ways.map(|(airport, signs)| scope.spawn(move || start(airport, signs)));
        ways.into_iter().filter_map(|way| way.join().expect("the bot plays on").err()).collect()
    });
    assert!(stuck.is_empty(), "{stuck:?}");
}

/// Careers of an average player at each airport.
const PLAYERS: u64 = 6;
/// Evenings such a player needs on average, times ten, and the most for one of them.
const EVENINGS: std::ops::RangeInclusive<usize> = 70..=95;
const LONGEST: usize = 10;
const DOGS: &str = "husky_express";

/// An airport ends while there is still something new: whoever plays with mistakes gets there in eight to
/// nine evenings.
#[test]
fn an_average_player_reaches_the_goal_in_time() {
    for airport in [
        "puddleton",
        "alpine_halt",
        "costa_mirage",
        "old_harbour",
        "fogmoor",
        "dune_gate",
        "aurora_north",
    ] {
        let there = content(airport);
        let careers: Vec<Career> = thread::scope(|scope| {
            let play = |seed| {
                let there = Arc::clone(&there);
                scope.spawn(move || clumsy::play(there, seed, (seed % 2) as usize, MOST))
            };
            let careers: Vec<_> = (1..=PLAYERS).map(play).collect();
            careers.into_iter().map(|career| career.join().expect("they play on")).collect()
        });
        let evenings: Vec<usize> = careers.iter().map(|career| career.days.len()).collect();
        println!("{airport}: {evenings:?} evenings");
        assert!(careers.iter().all(|career| career.is_won), "{airport}: {evenings:?}");
        let average = evenings.iter().sum::<usize>() * 10 / evenings.len();
        assert!(EVENINGS.contains(&average), "{airport}: {evenings:?}");
        assert!(evenings.iter().all(|evenings| *evenings <= LONGEST), "{airport}: {evenings:?}");
        // Forty dogs are asked for once more at most, by more than half of them.
        if airport == "alpine_halt" {
            let pleased = |career: &&Career| {
                let mut asked = career.days.iter().skip_while(|day| {
                    day.report.contracts.iter().all(|line| line.contract != DOGS)
                });
                asked.by_ref().take(2).any(|day| {
                    day.report.contracts.iter().any(|line| line.contract == DOGS && line.met)
                })
            };
            let happy = careers.iter().filter(pleased).count();
            println!("{happy} of {PLAYERS} please the dogs at the first or second try");
            assert!(happy * 2 > careers.len());
        }
        // A bad day hurts: nobody pays in full for it.
        for day in careers.iter().flat_map(|career| &career.days) {
            let report = &day.report;
            let is_bad = report.delivered * 100 < report.planned * GOOD_DAY;
            for line in report.contracts.iter().filter(|_| is_bad) {
                let full = there.contract(&line.contract).map_or(0, |contract| contract.reward);
                assert!(line.reward <= full / 2, "{airport}: {line:?} on a bad day");
            }
        }
    }
}
