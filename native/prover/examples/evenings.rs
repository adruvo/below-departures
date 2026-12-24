//! Plays the days of a saved career again and prints what each evening said about lost bags. Every
//! order of a career is in its save, so a player who was told something odd only has to send the
//! file. `cargo run --release -p prover --example evenings -- profile.json puddleton`.
//! With a day behind it also the machine of that day as text, and with a file behind that,
//! `9 case.json`, the airport as it was when nothing more was built on day 9. Such a case can be
//! played with other orders, written as in [`prover::orders`]: `case.json orders.txt`.

use std::path::Path;
use std::sync::Arc;

use prover::picture;
use sim::content::Content;
use sim::replay::Logged;
use sim::save::Save;
use sim::world::{Time, World};

fn main() {
    let words: Vec<String> = std::env::args().skip(1).collect();
    let word = |index: usize| words.get(index).map(String::as_str);
    let (Some(file), Some(airport)) = (word(0), word(1)) else {
        println!("which profile, and which airport?");
        return;
    };
    if airport.ends_with(".txt") {
        return try_out(file, airport);
    }
    let save = read(file, airport);
    let mut world = World::new(Arc::new(content(airport)), save.seed);
    let mut days: Vec<(u32, World)> = Vec::new();
    for Logged { clock, command } in save.log {
        evening(&mut world, Some(clock));
        if let Err(error) = world.apply(command.clone()) {
            println!("refused at {clock}: {error:?} {command:?}");
            return;
        }
        if world.time == Time::Day {
            days.retain(|(day, _)| *day != world.books.day);
            days.push((world.books.day, world.clone()));
        }
    }
    evening(&mut world, None);
    let wanted: Option<u32> = word(2).and_then(|day| day.parse().ok());
    let Some((_, world)) = days.iter().find(|(day, _)| Some(*day) == wanted) else { return };
    println!("{}", picture::of(world));
    for (_, flight) in world.flights.active() {
        let (open, close) = (flight.open / 20, flight.close / 20);
        let (gate, hall) = (flight.stand + 1, flight.source);
        let bags = flight.arrivals.iter().map(|bag| bag.tick / 20);
        let (first, last) = (bags.clone().min(), bags.max());
        let count = flight.arrivals.len();
        println!("hall {hall}, {count} bags {first:?} to {last:?}, gate {gate} {open} to {close}");
    }
    if let Some(target) = word(3) {
        let kept = Save { log: Vec::new(), ..world.save() };
        let text = serde_json::to_string(&kept).expect("saves hold plain data");
        std::fs::write(target, text).expect("the folder exists");
    }
}

/// One evening without the orders in a file and one with them.
fn try_out(case: &str, orders: &str) {
    let text = std::fs::read_to_string(case).expect("the case exists");
    let save: Save = serde_json::from_str(&text).expect("a case is a save");
    let content = Arc::new(content(&save.airport));
    let mut world = World::load(content, save).expect("the save fits");
    let mut before = world.clone();
    evening(&mut before, None);
    let orders = std::fs::read_to_string(orders).expect("the orders exist");
    if let Err(error) = prover::orders::follow(&mut world, &orders) {
        println!("refused: {error:?}");
    }
    println!("{}", picture::of(&world));
    println!("{} left, sold here: {:?}", world.books.money, world.books.parts);
    evening(&mut world, None);
}

/// Lets time pass to the next order, and tells about the day if it ends before that.
fn evening(world: &mut World, clock: Option<u32>) {
    let is_day = world.time == Time::Day;
    world.run_until(clock.unwrap_or(u32::MAX));
    if is_day && world.time == Time::Night {
        tell(world);
    }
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

/// The airport out of a profile of the game.
fn read(file: &str, airport: &str) -> Save {
    let text = std::fs::read_to_string(file).expect("the profile exists");
    let profile: serde_json::Value = serde_json::from_str(&text).expect("a profile is JSON");
    let world = profile["airports"][airport]["world"].as_str().expect("the airport was played");
    serde_json::from_str(world).expect("the game wrote it")
}

fn content(airport: &str) -> Content {
    let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../content");
    let read = |path: &str| std::fs::read_to_string(root.join(path)).expect("content files exist");
    let airport = read(&format!("airports/{airport}.json"));
    Content::parse(&read("parts.json"), &read("bags.json"), &read("airlines.json"), &airport)
        .expect("content is valid")
}
