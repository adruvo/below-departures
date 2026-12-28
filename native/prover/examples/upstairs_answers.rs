//! Which piece upstairs helps on a real evening, and which one harms? Plays the calendar of an airport with one
//! idea and tries every piece in front of every hall on every night.
//! `cargo run --release -p prover --example upstairs_answers -- fogmoor hold 1`

use std::cell::RefCell;
use std::sync::Arc;

use sim::Command;
use sim::world::World;

use prover::bot::Mind;
use prover::machine::Idea;
use prover::{calendar, evening, hall};

const MOST: usize = 9;

fn main() {
    let words: Vec<String> = std::env::args().skip(1).collect();
    let idea = Idea::ALL.into_iter().find(|(name, _)| *name == words[1]).expect("an idea").1;
    let seed = words[2].parse().expect("a seed");
    let nights = RefCell::new(Vec::new());
    let start = World::career(Arc::new(evening::content(&words[0])), seed);
    calendar::play_with(start, 0, Mind::Only(idea), MOST, |world| {
        nights.borrow_mut().push(world.clone());
    });
    for (night, mut world) in nights.into_inner().into_iter().enumerate() {
        let _ = world.apply(Command::Upstairs { stalls: Vec::new() });
        let (_, plain) = evening::play(&world);
        println!(
            "night {}: {} of {}, met {}",
            night + 1,
            plain.delivered,
            plain.planned,
            plain.met
        );
        for stall in hall::choices(&world) {
            let mut trial = world.clone();
            if trial.apply(Command::Upstairs { stalls: vec![stall.clone()] }).is_err() {
                continue;
            }
            let (_, day) = evening::play(&trial);
            let more = i64::from(day.delivered) - i64::from(plain.delivered);
            if more.abs() >= 10 || day.met != plain.met {
                let flight = stall.flight.as_deref().unwrap_or("");
                println!(
                    "  {:?} hall {} {flight}: {more:+}, met {}",
                    stall.piece,
                    stall.hall + 1,
                    day.met
                );
            }
        }
    }
}
