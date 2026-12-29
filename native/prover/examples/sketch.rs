//! Draws the plans of one kind of machine as text, with the reason when one cannot be built, and plays the day on it.
//! `cargo run -p prover --example sketch -- fogmoor loop 6` signs the first six contracts first, `-- fogmoor loop royal_visit,moor_farm` only those,
//! `-- fogmoor loop 20835` plays the schedule of a day, `-- aurora_north trunk 17 900` with a fuse that holds so much.

use std::path::Path;
use std::sync::Arc;

use prover::bot;
use prover::machine::{self, Idea};
use prover::picture;
use sim::Command;
use sim::content::Content;
use sim::units::TICKS_PER_SECOND;
use sim::world::{Time, World};

/// Numbers from here on are days since 1970, not a count of contracts.
const FIRST_DATE: usize = 10_000;

fn main() {
    let words: Vec<String> = std::env::args().skip(1).collect();
    let word = |index: usize| words.get(index).map(String::as_str).unwrap_or_default();
    let airport = if word(0).is_empty() { "fogmoor" } else { word(0) };
    let idea = Idea::named(word(1)).unwrap_or(Idea::Loop);
    let count: usize = if word(2).is_empty() { 1 } else { word(2).parse().unwrap_or(0) };
    let mut content = content(airport);
    content.airport.money = 10_000_000;
    if let Ok(fuse) = word(3).parse() {
        (content.airport.power, content.airport.first_power) = (Some(fuse), None);
    }
    let calendar = content.calendar.clone();
    let evenings = calendar.iter().flat_map(|calendar| &calendar.evenings);
    content.airport.damp = evenings.flat_map(|card| card.stays.damp.clone()).collect();
    content.airport.parcels.iter_mut().for_each(|parcel| parcel.cost = 0);
    let named = |index: usize, id: &str| {
        if count > 0 { index < count } else { word(2).split(',').any(|one| one == id) }
    };
    let contracts = content.airport.contracts.iter().enumerate();
    content.airport.signed = contracts
        .filter(|(index, contract)| named(*index, &contract.id))
        .map(|(_, contract)| contract.id.clone())
        .collect();
    content
        .airport
        .parts
        .extend(content.airport.unlocks.iter().flat_map(|unlock| unlock.parts.clone()));
    let world = if count >= FIRST_DATE {
        World::daily(&self::content(airport), count as u32)
    } else {
        World::new(Arc::new(content), 1)
    };
    for place in machine::sketches(&world, idea) {
        println!("{}", picture::draw(&world, &place));
        let mut world = world.clone();
        let built = world.apply(bot::rebuild(&world, place));
        println!("{built:?}");
        if built.is_ok() {
            let draws = watch(&mut world);
            tell(&world);
            tell_power(draws);
        }
    }
}

/// Plays the day and notes what it draws, once a second while somebody works.
fn watch(world: &mut World) -> Vec<u32> {
    let mut draws = Vec::new();
    if world.apply(Command::OpenDay).is_err() {
        return draws;
    }
    while world.time == Time::Day {
        for _ in 0..TICKS_PER_SECOND {
            bot::tend(world);
            world.step();
            world.drain_events();
            world.drain_motions();
        }
        draws.push(world.fuse.draw);
    }
    draws
}

/// Half of the time and nine tenths of it at most so much, and the mean.
fn tell_power(mut draws: Vec<u32>) {
    draws.sort_unstable();
    let part = |percent: usize| draws.get(draws.len() * percent / 100).copied().unwrap_or(0);
    let mean = draws.iter().sum::<u32>() / draws.len().max(1) as u32;
    println!("power: mean {mean}, half {}, nine tenths {}", part(50), part(90));
}

/// What came of the day.
fn tell(world: &World) {
    let Some(report) = world.report() else { return };
    println!("{} of {} bags, peak power {}", report.delivered, report.planned, world.fuse.peak);
    for damage in report.damages.iter().take(8) {
        println!("{:3} {:?}", damage.bags, damage.why);
    }
    for line in report.flights.iter().filter(|line| line.loaded < line.planned) {
        let flight = &world.content.airport.flights[usize::from(line.flight)];
        println!("{} {}/{}", flight.code, line.loaded, line.planned);
    }
}

fn content(airport: &str) -> Content {
    let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../content");
    let read = |path: &str| std::fs::read_to_string(root.join(path)).expect("content files exist");
    Content::read(airport, read).expect("content is valid")
}
