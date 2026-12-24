//! Plays the last day of an airport again and prints what its evening said about lost bags. The game
//! keeps the airport of the last morning beside the save, and every order since then is in the
//! save, so a player who was told something odd only has to send these two files:
//! `cargo run --release -p prover --example evenings -- 0_puddleton.morning 0_puddleton.json`.
//! With a third file also the airport as it was when nothing more was built that day. Such a case
//! can be played with other orders, written as in [`prover::orders`]: `case.json orders.txt`.

use std::path::Path;
use std::sync::Arc;

use prover::picture;
use sim::content::Content;
use sim::save::Save;
use sim::world::World;

fn main() {
    let words: Vec<String> = std::env::args().skip(1).collect();
    let (Some(first), Some(second)) = (words.first(), words.get(1)) else {
        println!("which morning, and which save?");
        return;
    };
    if second.ends_with(".txt") {
        return try_out(first, second);
    }
    let (morning, save) = (read(first), read(second));
    let content = Arc::new(content(&morning.airport));
    let known = morning.log.len();
    let mut world = World::load(content, morning).expect("the morning fits");
    if let Err(error) = world.catch_up(save.log.get(known..).unwrap_or_default()) {
        println!("this save does not belong to this morning: {error:?}");
        return;
    }
    println!("{}", picture::of(&world));
    for (_, flight) in world.flights.active() {
        let (open, close) = (flight.open / 20, flight.close / 20);
        let (gate, hall) = (flight.stand + 1, flight.source);
        let bags = flight.arrivals.iter().map(|bag| bag.tick / 20);
        let (first, last) = (bags.clone().min(), bags.max());
        let count = flight.arrivals.len();
        println!("hall {hall}, {count} bags {first:?} to {last:?}, gate {gate} {open} to {close}");
    }
    if let Some(target) = words.get(2) {
        let kept = Save { log: Vec::new(), ..world.save() };
        let text = serde_json::to_string(&kept).expect("saves hold plain data");
        std::fs::write(target, text).expect("the folder exists");
    }
    evening(&mut world);
}

/// One evening without the orders in a file and one with them.
fn try_out(case: &str, orders: &str) {
    let save = read(case);
    let content = Arc::new(content(&save.airport));
    let mut world = World::load(content, save).expect("the save fits");
    let mut before = world.clone();
    evening(&mut before);
    let orders = std::fs::read_to_string(orders).expect("the orders exist");
    if let Err(error) = prover::orders::follow(&mut world, &orders) {
        println!("refused: {error:?}");
    }
    println!("{}", picture::of(&world));
    println!("{} left, sold here: {:?}", world.books.money, world.books.parts);
    evening(&mut world);
}

/// Lets the rest of the day pass and tells about it.
fn evening(world: &mut World) {
    world.run_until(u32::MAX);
    tell(world);
}

fn tell(world: &World) {
    let Some(report) = world.report() else { return };
    println!("day {}: {} of {} bags", report.day, report.delivered, report.planned);
    let code = |id: &u8| world.content.airport.flights[usize::from(*id)].code.as_str();
    for damage in report.damages.iter().take(8) {
        let why = &damage.why;
        let flights: Vec<&str> = why.flights.iter().map(code).collect();
        println!(
            "  {:3} {:?} at {},{} since {} flights {flights:?} halls {:?} gate, other, seconds {:?}",
            damage.bags,
            why.cause,
            why.place.x,
            why.place.y,
            why.since / 20,
            why.halls,
            (why.gate.map(|gate| gate + 1), why.other.map(|gate| gate + 1), why.seconds),
        );
    }
}

fn read(file: &str) -> Save {
    let text = std::fs::read_to_string(file).expect("the file exists");
    let save: serde_json::Value = serde_json::from_str(&text).expect("the game wrote it");
    let airport = save["airport"].as_str().expect("it says where it is from");
    Save::read(&content(airport), &text).expect("the game wrote it")
}

fn content(airport: &str) -> Content {
    let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../content");
    let read = |path: &str| std::fs::read_to_string(root.join(path)).expect("content files exist");
    let airport = read(&format!("airports/{airport}.json"));
    Content::parse(&read("parts.json"), &read("bags.json"), &read("airlines.json"), &airport)
        .expect("content is valid")
}
