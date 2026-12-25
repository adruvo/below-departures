//! The machine of a real day from somebody who saved money: slower belts, or a machine less. Which
//! single sign helps most? Tries a splitter, a diverter for one flight and the same signs "when full ahead" wherever a belt can reach another one.
//! `cargo run --release -p prover --example small_answers -- 120 costa_mirage 8 9 10` with so many
//! places a day.

use std::collections::BTreeSet;
use std::sync::Mutex;
use std::sync::atomic::{AtomicUsize, Ordering};

use prover::evening;
use sim::Command;
use sim::grid::Cell;
use sim::part::{PartKind, PartSpec};
use sim::planner;
use sim::rule::{Condition, Rule};
use sim::world::World;

const THREADS: usize = 4;
/// Fields a new link between two belts may have.
const REACH: i16 = 6;
/// So many places are tried with every flight.
const CLOSER: usize = 6;

/// A sign on a belt and the belt that leads from its side to another one.
#[derive(Clone)]
struct Place {
    sign: PartSpec,
    link: Vec<PartSpec>,
}

#[derive(Clone)]
struct Try {
    place: usize,
    what: String,
    kind: PartKind,
    rule: Option<Rule>,
}

fn main() {
    let words: Vec<String> = std::env::args().skip(1).collect();
    let most: usize = words[0].parse().expect("a number of places");
    for day in &words[2..] {
        look_at(&words[1], day.parse().expect("a day"), most);
    }
}

fn look_at(airport: &str, day: u32, most: usize) {
    let mut world = evening::before(airport, day);
    world.books.money += 100_000;
    for (name, world) in saved(&world) {
        look_closer(&format!("{airport} {day} {name}"), &world, most);
    }
}

/// Belts one class slower, and the same hall with a scanner or a store less, each once.
fn saved(world: &World) -> Vec<(String, World)> {
    let mut all = Vec::new();
    for (from, to) in
        [(PartKind::ExpressBelt, PartKind::FastBelt), (PartKind::FastBelt, PartKind::Belt)]
    {
        let of_kind = world.layout.iter().filter(|(_, part)| part.spec.kind == from);
        let place: Vec<PartSpec> =
            of_kind.map(|(_, part)| PartSpec { kind: to, ..part.spec.clone() }).collect();
        all.push((format!("{from:?} as {to:?}"), Command::Edit { remove: Vec::new(), place }));
    }
    let is_spare = |kind| matches!(kind, PartKind::Scanner | PartKind::BigScanner);
    let spare = world.layout.sorted_ids().into_iter().map(|id| &world.layout.part(id).spec);
    for spec in spare.filter(|spec| is_spare(spec.kind)).step_by(3).take(3) {
        let belt = PartSpec::new(PartKind::FastBelt, spec.cell, spec.dir);
        let Cell { x, y } = spec.cell;
        all.push((
            format!("no {:?} at {x},{y}", spec.kind),
            Command::Edit { remove: vec![spec.cell], place: vec![belt] },
        ));
    }
    let mut worlds = Vec::new();
    for (name, order) in all {
        let mut world = world.clone();
        if world.apply(order).is_ok() {
            worlds.push((name, world));
        }
    }
    worlds
}

fn look_closer(name: &str, world: &World, most: usize) {
    let (_, plain) = evening::play(world);
    println!("{name}: {} of {}, met {}", plain.delivered, plain.planned, plain.met);
    if plain.delivered == plain.planned {
        return;
    }
    let all = places(world);
    let step = all.len().div_ceil(most).max(1);
    let places: Vec<Place> = all.into_iter().step_by(step).collect();
    let mut tries = Vec::new();
    for place in 0..places.len() {
        let of = |what: &str, kind, rule| Try { place, what: what.into(), kind, rule };
        tries.push(of("splitter", PartKind::Splitter, None));
        tries.push(of("full", PartKind::Diverter, Some(Rule::default().when_full())));
    }
    let mut results = run(world, &places, &tries);
    results.sort_by_key(|(_, delivered)| std::cmp::Reverse(*delivered));
    let mut near = BTreeSet::new();
    for (index, _) in &results {
        if near.len() < CLOSER {
            near.insert(tries[*index].place);
        }
    }
    let first = tries.len();
    for place in near {
        for (id, _) in world.flights.active() {
            let code = &world.content.airport.flights[usize::from(id)].code;
            let rule =
                Rule { condition: Condition::Flight { flights: vec![id] }, ..Rule::default() };
            let of = |what: String, rule| Try { place, what, kind: PartKind::Diverter, rule };
            tries.push(of(format!("{code} full"), Some(rule.clone().when_full())));
            tries.push(of(code.clone(), Some(rule)));
        }
    }
    let more = run(world, &places, &tries[first..]);
    results.extend(more.into_iter().map(|(index, delivered)| (index + first, delivered)));
    results.sort_by_key(|(_, delivered)| std::cmp::Reverse(*delivered));
    for is_full in [true, false] {
        let mine = |index: usize| tries[index].what.contains("full") == is_full;
        let found: Vec<_> = results.iter().filter(|(index, _)| mine(*index)).collect();
        let worse = found.iter().filter(|(_, count)| *count < plain.delivered).count();
        let better = found.iter().filter(|(_, count)| *count > plain.delivered).count();
        println!("  full {is_full}: {better} help, {worse} harm, of {}", found.len());
        let told = found.iter().take(3).chain(found.last());
        for (index, delivered) in told {
            let (tried, place) = (&tries[*index], &places[tries[*index].place]);
            let Cell { x, y } = place.sign.cell;
            let (dir, links) = (place.sign.dir, place.link.len());
            println!(
                "    {delivered} {} at {x},{y} {dir:?} left {} links {links}",
                tried.what, place.sign.mirror
            );
        }
    }
}

fn places(world: &World) -> Vec<Place> {
    let layout = &world.layout;
    let mut all = Vec::new();
    for id in layout.sorted_ids() {
        let spec = &layout.part(id).spec;
        if !spec.kind.is_belt() {
            continue;
        }
        for mirror in [false, true] {
            let sign = PartSpec::new(PartKind::Diverter, spec.cell, spec.dir).mirrored(mirror);
            let side = sign.exit_side().1;
            let end = (1..=REACH).find(|step| layout.at(spec.cell.offset(side, *step)).is_some());
            let Some(end) = end else { continue };
            let taker = &layout.part_at(spec.cell.offset(side, end)).expect("it is there").spec;
            if !taker.kind.is_belt() || taker.dir == side.back() {
                continue;
            }
            let path: Vec<Cell> = (1..end).map(|step| spec.cell.offset(side, step)).collect();
            let link = planner::belts(layout, spec.kind, &path, side);
            all.push(Place { sign, link });
        }
    }
    all
}

fn run(world: &World, places: &[Place], tries: &[Try]) -> Vec<(usize, u32)> {
    let (next, done) = (AtomicUsize::new(0), Mutex::new(Vec::new()));
    let work = || {
        loop {
            let index = next.fetch_add(1, Ordering::Relaxed);
            let Some(tried) = tries.get(index) else { return };
            let place = &places[tried.place];
            let mut sign = PartSpec { kind: tried.kind, ..place.sign.clone() };
            if let Some(rule) = &tried.rule {
                sign = sign.with_rule(rule.clone());
            }
            let mut world = world.clone();
            let place = place.link.iter().cloned().chain([sign]).collect();
            if world.apply(Command::Edit { remove: Vec::new(), place }).is_ok() {
                let (_, outcome) = evening::play(&world);
                done.lock().expect("nobody panicked").push((index, outcome.delivered));
            }
        }
    };
    std::thread::scope(|scope| {
        for _ in 0..THREADS {
            scope.spawn(work);
        }
    });
    done.into_inner().expect("nobody panicked")
}
