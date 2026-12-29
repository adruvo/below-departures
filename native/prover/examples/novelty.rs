//! How much of the machine that wins is new: `cargo run --release -p prover --example novelty`. For every airport
//! with a calendar it takes the plan of the last day of each winner of the airport before, carries it over to
//! the place where most of it fits, and counts how many parts of the new winner do not stand there already.

use std::collections::BTreeSet;
use std::path::Path;
use std::sync::Arc;

use prover::bot::Mind;
use prover::calendar;
use prover::copy;
use prover::machine::Idea;
use sim::content::Content;
use sim::grid::{Cell, Dir};
use sim::part::PartKind;
use sim::part::PartSpec;
use sim::world::World;

const DAYS: usize = 14;
/// Airports in the order of the game with the ideas that win there, the best one first.
const WINNERS: [(&str, [Idea; 2]); 8] = [
    ("puddleton", [Idea::Comb, Idea::Comb]),
    ("alpine_halt", [Idea::Comb, Idea::Trunk]),
    ("costa_mirage", [Idea::Trunk, Idea::Loop]),
    ("old_harbour", [Idea::Trunk, Idea::Loft]),
    ("fogmoor", [Idea::Loop, Idea::Hold]),
    ("dune_gate", [Idea::Carts, Idea::Isles]),
    ("aurora_north", [Idea::Shifts, Idea::Carts]),
    ("meridian", [Idea::Doors, Idea::Hours]),
];

fn main() {
    let last: Vec<Vec<(Idea, World)>> = std::thread::scope(|scope| {
        let runs: Vec<_> = WINNERS
            .into_iter()
            .map(|(airport, ideas)| {
                scope.spawn(move || ideas.map(|idea| (idea, end_of(airport, idea))).into())
            })
            .collect();
        runs.into_iter().map(|run| run.join().expect("the bot plays on")).collect()
    });
    for winners in last.iter().filter(|winners| winners[0].0 != winners[1].0) {
        let [(one, first), (other, second)] = &winners[..] else { continue };
        let (airport, percent) = (&first.content.airport.id, new_parts(first, second));
        println!("{airport}: {other:?} differs {percent}% from {one:?} at the same place");
    }
    for (old, new) in last.iter().zip(&last[1..]) {
        for (idea, world) in new {
            for (before, known) in old {
                println!(
                    "{} {idea:?}: {}% differ from {before:?} at {}",
                    world.content.airport.id,
                    new_parts(known, world),
                    known.content.airport.id
                );
            }
        }
    }
}

fn end_of(airport: &str, idea: Idea) -> World {
    let read = |name: &str| {
        let folder = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../content");
        std::fs::read_to_string(folder.join(name)).expect("content files exist")
    };
    let content = Arc::new(Content::read(airport, read).expect("content is valid"));
    calendar::play(content, 1, 0, Mind::Only(idea), DAYS).world
}

/// Percent of the parts that a carried machine does not have in the same place, the same way round.
fn new_parts(old: &World, new: &World) -> usize {
    let parts = |specs: &mut dyn Iterator<Item = &PartSpec>| -> BTreeSet<(Cell, PartKind, Dir)> {
        specs
            .filter(|spec| !spec.kind.is_fixed())
            .map(|spec| (spec.cell, spec.kind, spec.dir))
            .collect()
    };
    let mine = parts(&mut new.layout.iter().map(|(_, part)| &part.spec));
    let known = copy::moved(old, new).into_iter();
    let most =
        known.map(|place| parts(&mut place.iter()).intersection(&mine).count()).max().unwrap_or(0);
    100 - most * 100 / mine.len().max(1)
}
