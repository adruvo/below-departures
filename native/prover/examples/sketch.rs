//! Draws the plans of one kind of machine as text, with the reason when one cannot be built, and plays the day on it.
//! `cargo run -p prover --example sketch -- fogmoor loop 6` signs the first six contracts first, `-- fogmoor loop royal_visit` only that one,
//! `-- fogmoor loop 20835` plays the schedule of a day.

use std::collections::BTreeMap;
use std::path::Path;
use std::sync::Arc;

use prover::bot;
use prover::machine::{self, Idea};
use sim::content::Content;
use sim::grid::{Cell, Dir};
use sim::part::{PartKind, PartSpec};
use sim::world::World;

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
    content.airport.parcels.iter_mut().for_each(|parcel| parcel.cost = 0);
    let named = |index: usize, id: &str| if count > 0 { index < count } else { id == word(2) };
    let contracts = content.airport.contracts.iter().enumerate();
    content.airport.signed = contracts
        .filter(|(index, contract)| named(*index, &contract.id))
        .map(|(_, contract)| contract.id.clone())
        .collect();
    content.airport.parts.extend(content.airport.unlocks.concat());
    let world = if count >= FIRST_DATE {
        World::daily(&self::content(airport), count as u32)
    } else {
        World::new(Arc::new(content), 1)
    };
    for place in machine::sketches(&world, idea) {
        println!("{}", picture(&world, &place));
        let mut world = world.clone();
        let built = world.apply(bot::rebuild(&world, place));
        println!("{built:?}");
        if built.is_ok() {
            bot::run_day(&mut world);
            tell(&world);
        }
    }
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

fn picture(world: &World, place: &[PartSpec]) -> String {
    let mut signs: BTreeMap<Cell, char> = BTreeMap::new();
    for spec in place {
        let sign = sign(spec);
        signs.extend(spec.cells().map(|cell| (cell, sign)));
    }
    let (width, height) = world.layout.size();
    let row = |y: i16, is_upstairs: bool| -> String {
        let cell = |x: i16| {
            let below = Cell::new(x, y);
            let cell = if is_upstairs { below.other_floor() } else { below };
            let empty = if world.layout.is_usable(cell) { '.' } else { ' ' };
            signs.get(&cell).copied().unwrap_or(empty)
        };
        (0..width).map(cell).collect()
    };
    let floor = |is_upstairs: bool| (0..height).map(move |y| (y, is_upstairs));
    let floors = 0..world.content.airport.floors;
    let rows = floors.rev().flat_map(|above| floor(above > 0));
    rows.map(|(y, is_upstairs)| row(y, is_upstairs)).collect::<Vec<_>>().join("\n")
}

fn sign(spec: &PartSpec) -> char {
    match spec.kind {
        kind if kind.is_belt() || kind.is_track() => match spec.dir {
            Dir::North => '^',
            Dir::East => '>',
            Dir::South => 'v',
            Dir::West => '<',
        },
        PartKind::Crossing => '+',
        PartKind::Splitter => 'Y',
        PartKind::Reader => 'R',
        PartKind::Diverter => 'D',
        PartKind::Scanner | PartKind::BigScanner => 'S',
        PartKind::SecondLook => '2',
        PartKind::Store => '#',
        PartKind::Tower => 'T',
        PartKind::LostFound => 'L',
        PartKind::CartStart => 'C',
        PartKind::CartEnd => 'c',
        _ => '?',
    }
}

fn content(airport: &str) -> Content {
    let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../content");
    let read = |path: &str| std::fs::read_to_string(root.join(path)).expect("content files exist");
    let airport = read(&format!("airports/{airport}.json"));
    Content::parse(&read("parts.json"), &read("bags.json"), &read("airlines.json"), &airport)
        .expect("content is valid")
}
