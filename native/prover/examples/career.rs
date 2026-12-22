//! Prints what the bot lived through, one line per day: the numbers behind money and pacing.
//! `cargo run --release -p prover --example career -- puddleton 1 16 mail_run room`,
//! or with one kind of machine only `-- costa_mirage 1 16 - - loop`

use std::path::Path;
use std::sync::Arc;

use prover::bot::{self, Mind, Wish};
use prover::machine::Idea;
use sim::content::Content;
use sim::part::PartKind;
use sim::world::{Time, World};
use sim::{Command, units};

fn main() {
    let mut words = std::env::args().skip(1);
    let airport = words.next().unwrap_or_else(|| "puddleton".into());
    let mut number =
        |default: u32| words.next().and_then(|word| word.parse().ok()).unwrap_or(default);
    let (seed, days) = (number(1), number(16));
    let wish = words.next().filter(|word| word != "-");
    let keeps_room = words.next().is_some_and(|word| word == "room");
    let mind = match words.next().as_deref() {
        Some("comb") => Mind::Only(Idea::Comb),
        Some("trunk") => Mind::Only(Idea::Trunk),
        Some("loop") => Mind::Only(Idea::Loop),
        _ => Mind::Open,
    };
    // Days it goes on after the goal, for the medals.
    let mut more: u32 = words.next().and_then(|word| word.parse().ok()).unwrap_or(1);
    let mut world = World::new(content(&airport), u64::from(seed));
    println!(
        "day flights planned loaded on_time  met  peak (second, upstairs) floor money before/spent/after energy compact"
    );
    for _ in 0..days {
        let before = world.books.money;
        let wish = wish.as_deref().map(|contract| Wish { contract, keeps_room });
        bot::prepare(&mut world, wish, mind);
        let built = world.books.money;
        let trouble = world.trouble;
        let peak = watch_day(&mut world);
        let Some(report) = world.report() else { break };
        let met = report.contracts.iter().filter(|contract| contract.met).count();
        println!(
            "{:3} {:7} {:7} {:6} {:7} {:2}/{:<2} {:5} ({}, {}) {:5} {:6}/{}/{} {} {} {:?} racks {} scanners {} mains {} towers {}",
            report.day,
            report.flights.len(),
            report.planned,
            report.delivered,
            report.on_time,
            met,
            report.contracts.len(),
            peak.bags,
            peak.second,
            peak.upstairs,
            peak.average,
            before,
            i64::from(before) - i64::from(built),
            world.books.money,
            report.energy,
            report.compact,
            report.medals,
            count(&world, PartKind::Store),
            count(&world, PartKind::Scanner),
            count(&world, PartKind::Reader),
            count(&world, PartKind::Tower),
        );
        let short: Vec<String> = report
            .flights
            .iter()
            .filter(|line| line.loaded < line.planned)
            .map(|line| {
                let flight = &world.content.airport.flights[line.flight as usize];
                format!("{} {}/{}", flight.code, line.loaded, line.planned)
            })
            .collect();
        println!("     losses {:?} {}", report.losses, short.join(", "));
        println!("     trouble {trouble:?} tip {:?}", report.tip);
        let wish_done = wish.is_none_or(|wish| world.books.has_signed(wish.contract));
        if world.books.finished && wish_done {
            more -= 1;
        }
        if more == 0 {
            break;
        }
    }
    println!(
        "finished {}, best medals {:?}, {} minutes open",
        world.books.finished,
        world.books.medals,
        world.clock / units::seconds(60)
    );
}

fn count(world: &World, kind: PartKind) -> usize {
    world.layout.iter().filter(|(_, part)| part.spec.kind == kind).count()
}

/// How full it gets below ground.
#[derive(Default)]
struct Peak {
    /// Most bags at once, and the second of the day it happened.
    bags: usize,
    second: u32,
    /// Most bags at once that could not get into the hall yet.
    upstairs: usize,
    /// Bags below, averaged over the day.
    average: usize,
}

fn watch_day(world: &mut World) -> Peak {
    let mut peak = Peak::default();
    let (mut sum, mut steps) = (0, 0);
    if world.apply(Command::OpenDay).is_err() {
        return peak;
    }
    while world.time == Time::Day {
        bot::tend(world);
        world.step();
        world.drain_events();
        world.drain_motions();
        let waiting: usize = world.queues.iter().map(|queue| queue.len()).sum();
        let below = world.bags.len() - waiting;
        peak.upstairs = peak.upstairs.max(waiting);
        if below > peak.bags {
            (peak.bags, peak.second) = (below, steps as u32 / units::TICKS_PER_SECOND);
        }
        sum += below;
        steps += 1;
    }
    peak.average = sum / steps.max(1);
    peak
}

fn content(airport: &str) -> Arc<Content> {
    let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../content");
    let read = |path: &str| std::fs::read_to_string(root.join(path)).expect("content files exist");
    let airport = read(&format!("airports/{airport}.json"));
    let content =
        Content::parse(&read("parts.json"), &read("bags.json"), &read("airlines.json"), &airport);
    Arc::new(content.expect("content is valid"))
}
