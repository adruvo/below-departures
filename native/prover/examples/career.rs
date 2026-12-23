//! Prints what the bot lived through, one line per day: the numbers behind money and pacing.
//! `cargo run --release -p prover --example career -- puddleton 1 16 mail_run room`,
//! or with one kind of machine only `-- costa_mirage 1 16 - - loop`.
//! With `KEEP` set to a folder every night is kept there, ready to open, for `save=` of tools/look.gd.
//! With `DREAMS` set in the environment it also says what came of each contract it left alone.

use std::path::Path;
use std::sync::Arc;

use prover::bot::{self, Mind, Wish};
use prover::machine::Idea;
use sim::content::Content;
use sim::part::PartKind;
use sim::report::Report;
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
    let idea = words.next().and_then(|word| Idea::named(&word));
    let mind = idea.map_or(Mind::Open, Mind::Only);
    let tells_dreams = std::env::var_os("DREAMS").is_some();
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
        if let Some(folder) = std::env::var_os("KEEP") {
            let file = format!("{airport}_{:02}.json", world.books.day);
            std::fs::write(Path::new(&folder).join(file), world.to_json()).expect("KEEP exists");
        }
        if tells_dreams {
            tell_dreams(&world, mind);
        }
        let trouble = world.trouble;
        let peak = watch_day(&mut world);
        let Some(report) = world.report() else { break };
        let met = report.contracts.iter().filter(|contract| contract.met).count();
        println!(
            "{:3} {:7} {:7} {:6} {:7} {:2}/{:<2} {:5} ({}, {}) {:5} {:6}/{}/{} {} {} {:?} racks {} scanners {} mains {} towers {} power {} blown {}",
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
            world.fuse.peak,
            world.fuse.blown,
        );
        println!("     losses {:?} {}", report.losses, short(&world, report));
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

/// The flights that did not get all of their bags.
fn short(world: &World, report: &Report) -> String {
    let lines = report.flights.iter().filter(|line| line.loaded < line.planned);
    let short = lines.map(|line| {
        let flight = &world.content.airport.flights[line.flight as usize];
        format!("{} {}/{}", flight.code, line.loaded, line.planned)
    });
    short.collect::<Vec<_>>().join(", ")
}

/// What would have come of the contracts that were not signed. Set `DREAMS` to see it.
fn tell_dreams(world: &World, mind: Mind) {
    for (contract, report) in bot::dreams(world, mind) {
        let met = report.contracts.iter().filter(|contract| contract.met).count();
        println!(
            "     not {contract}: {met}/{} {:?} {}",
            report.contracts.len(),
            report.losses,
            short(world, &report)
        );
    }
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
