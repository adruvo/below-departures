//! A plan that loses nothing is not warned about. A player who is told that a good machine is wrong
//! stops to believe the signs.

use std::thread;

use prover::bot::{self, Mind};
use prover::machine::Idea;
use sim::world::World;

use crate::content;

const DAYS: u32 = 14;

/// The nights before a day without a loss on which the plan was said to be wrong all the same.
fn false_alarms(airport: &'static str, idea: Idea) -> Vec<String> {
    let mut world = World::new(content(airport), 1);
    let mut alarms = Vec::new();
    for _ in 0..DAYS {
        bot::prepare(&mut world, None, Mind::Only(idea));
        let (day, faults) = (world.books.day, world.faults());
        bot::run_day(&mut world);
        let is_perfect = world.report().is_some_and(|report| report.delivered == report.planned);
        if is_perfect {
            alarms.extend(faults.iter().map(|fault| format!("{airport} day {day}: {fault:?}")));
        }
    }
    alarms
}

#[test]
fn a_day_without_a_loss_had_no_warning() {
    let machines = [
        ("puddleton", Idea::Comb),
        ("alpine_halt", Idea::Comb),
        ("costa_mirage", Idea::Trunk),
        ("costa_mirage", Idea::Loop),
        ("old_harbour", Idea::Comb),
        ("old_harbour", Idea::Trunk),
        ("fogmoor", Idea::Loop),
        ("fogmoor", Idea::Hold),
        ("dune_gate", Idea::Carts),
        ("dune_gate", Idea::Isles),
        ("aurora_north", Idea::Trunk),
        ("aurora_north", Idea::Carts),
        ("meridian", Idea::Mix(0)),
        ("meridian", Idea::Mix(1)),
    ];
    let alarms: Vec<String> = thread::scope(|scope| {
        let careers: Vec<_> = machines
            .into_iter()
            .map(|(airport, idea)| scope.spawn(move || false_alarms(airport, idea)))
            .collect();
        careers.into_iter().flat_map(|career| career.join().expect("the bot plays on")).collect()
    });
    assert!(alarms.is_empty(), "{alarms:#?}");
}
