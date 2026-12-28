//! Every thing of the lost and found comes to light in a career of the bot, when somebody follows the rumour.

use std::collections::BTreeSet;
use std::sync::Arc;
use std::thread;

use prover::bot::Mind;
use prover::calendar;
use sim::Command;
use sim::grid::Dir;
use sim::keepsake::{Deed, found};
use sim::part::{PartKind, PartSpec};
use sim::world::World;

use crate::content;

const SEEDS: [u64; 3] = [1, 2, 3];
const MOST: usize = 16;

/// A belt on every chalk cross that nothing covers.
fn follow_the_crosses(world: &mut World) {
    let content = Arc::clone(&world.content);
    for thing in content.keepsakes.values() {
        let Deed::Lay { area } = thing.deed else { continue };
        if thing.airport != content.airport.id || !world.has_heard_of(thing) {
            continue;
        }
        if area.cells().any(|cell| world.layout.part_at(cell).is_some()) {
            continue;
        }
        let free = area.cells().find(|cell| world.layout.is_ground(*cell));
        let place = free.map(|cell| PartSpec::new(PartKind::Belt, cell, Dir::East));
        // A field behind tape waits for another evening.
        let _ =
            world.apply(Command::Edit { remove: Vec::new(), place: place.into_iter().collect() });
    }
}

fn finds(airport: &str, seed: u64) -> BTreeSet<String> {
    let world = World::career(content(airport), seed);
    let career = calendar::play_with(world, 0, Mind::Open, MOST, follow_the_crosses);
    let flags = &career.world.books.memory.flags;
    let things = career.world.content.keepsakes.keys();
    things.filter(|id| flags.contains(&found(id))).cloned().collect()
}

#[test]
fn whoever_follows_the_rumours_finds_everything() {
    let mut missing = Vec::new();
    for airport in [
        "puddleton",
        "alpine_halt",
        "costa_mirage",
        "old_harbour",
        "fogmoor",
        "dune_gate",
        "aurora_north",
    ] {
        let all: BTreeSet<String> = thread::scope(|scope| {
            let careers = SEEDS.map(|seed| scope.spawn(move || finds(airport, seed)));
            careers
                .into_iter()
                .flat_map(|career| career.join().expect("the bot plays on"))
                .collect()
        });
        println!("{airport}: {all:?}");
        let here = content(airport);
        // What a wish brings to light, tests/wishes proves: this bot does not try wishes.
        let is_open = |deed: &Deed| !matches!(deed, Deed::Please { .. });
        let things = here.keepsakes.iter().filter(|(_, thing)| thing.airport == airport);
        let left = things.filter(|(id, thing)| is_open(&thing.deed) && !all.contains(*id));
        missing.extend(left.map(|(id, _)| id.clone()));
    }
    assert!(missing.is_empty(), "nobody found {missing:?}");
}
