//! The performance budget of the design: 60,000 bags on 20,000 parts, one step under 4 ms.
//!
//! `cargo bench -p prover` prints the times and fails when a step is over budget.

use std::path::Path;
use std::time::{Duration, Instant};

use criterion::{Criterion, criterion_group, criterion_main};
use prover::stress;
use sim::Command;
use sim::content::Content;
use sim::geometry::Window;
use sim::grid::{Cell, Dir};
use sim::part::{PartKind, PartSpec};
use sim::snapshot::{Look, Snapshot};
use sim::world::World;

const BLOCKS: i16 = 155;
const BUDGET: Duration = Duration::from_millis(4);

fn content() -> Content {
    let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../content");
    let read = |path: &str| std::fs::read_to_string(root.join(path)).expect("files exist");
    Content::parse(
        &read("parts.json"),
        &read("bags.json"),
        &read("airlines.json"),
        &read("airports/puddleton.json"),
    )
    .expect("content is valid")
}

fn step(world: &mut World) {
    world.step();
    world.drain_events();
    world.drain_motions();
}

fn budget(criterion: &mut Criterion) {
    let mut world = stress::world(&content(), BLOCKS).expect("the machine fits");
    let (bags, parts) = (world.bags.len(), world.layout.iter().count());
    println!("{bags} bags, {parts} parts, {} lines", world.network.iter().count());
    assert!(bags >= 60_000 && parts >= 20_000);
    (0..200).for_each(|_| step(&mut world));
    let start = Instant::now();
    (0..500).for_each(|_| step(&mut world));
    let average = start.elapsed() / 500;
    println!("one step takes {average:?} on average, {BUDGET:?} are allowed");
    assert!(average < BUDGET);

    criterion.bench_function("step", |bencher| bencher.iter(|| step(&mut world)));
    let mut snapshot = Snapshot::default();
    criterion.bench_function("snapshot", |bencher| {
        bencher.iter(|| snapshot.build(&world, &Look::default(), Window::EVERYTHING));
    });
    let belt = PartSpec::new(PartKind::Belt, Cell::new(200, 1), Dir::East);
    criterion.bench_function("place and undo one belt", |bencher| {
        bencher.iter(|| {
            let place = vec![belt.clone()];
            world.apply(Command::Edit { remove: Vec::new(), place }).expect("free ground");
            world.apply(Command::Undo).expect("just placed");
        });
    });
}

criterion_group!(benches, budget);
criterion_main!(benches);
