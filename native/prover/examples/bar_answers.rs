//! Where a hold bar helps on a real day, and where it does harm: tries one bar on many belts of a
//! recorded career with everything it can wait for.
//! `cargo run --release -p prover --example bar_answers -- 60 aurora_north 5 10 14`

use std::cmp::Reverse;
use std::sync::Mutex;
use std::sync::atomic::{AtomicUsize, Ordering};

use prover::evening::{self, Outcome};
use sim::Command;
use sim::grid::Cell;
use sim::hold::Until;
use sim::part::{Config, PartKind, PartSpec};
use sim::shape::{BeltShape, belt_shape};
use sim::world::World;

const THREADS: usize = 4;
/// So many bars at most, one after the other.
const BARS: usize = 3;

fn main() {
    let words: Vec<String> = std::env::args().skip(1).collect();
    let most: usize = words[0].parse().expect("a number of places");
    for day in &words[2..] {
        let mut world = evening::before(&words[1], day.parse().expect("a day"));
        world.books.money += 100_000;
        look_at(&format!("{} {day}", words[1]), &world, most, BARS);
        for (from, to) in [
            (PartKind::Belt, PartKind::FastBelt),
            (PartKind::FastBelt, PartKind::ExpressBelt),
            (PartKind::ExpressBelt, PartKind::FastBelt),
        ] {
            let place: Vec<PartSpec> = (world.layout.iter())
                .filter(|(_, part)| part.spec.kind == from)
                .map(|(_, part)| PartSpec { kind: to, ..part.spec.clone() })
                .collect();
            let mut other = world.clone();
            if !place.is_empty() && other.apply(Command::Edit { remove: Vec::new(), place }).is_ok()
            {
                look_at(&format!("{} {day} {from:?} as {to:?}", words[1]), &other, most, BARS);
            }
        }
    }
}

fn look_at(name: &str, world: &World, most: usize, left: usize) {
    let (after, plain) = evening::play(world);
    println!(
        "{name}: {} of {}, met {}, energy {}, peak {}, blown {}, profit {}",
        plain.delivered,
        plain.planned,
        plain.met,
        plain.energy,
        after.fuse.peak,
        after.fuse.blown,
        plain.profit
    );
    let layout = &world.layout;
    let is_plain =
        |spec: &PartSpec| spec.kind.is_belt() && belt_shape(layout, spec) == BeltShape::Straight;
    let places = layout.sorted_where(is_plain);
    let step = places.len().div_ceil(most).max(1);
    let mut tries = Vec::new();
    for id in places.into_iter().step_by(step) {
        let spec = &layout.part(id).spec;
        let mut waits: Vec<Until> = [4, 10, 20, 40].map(Until::Bags).into();
        waits.extend((0..world.content.airport.stands.len() as u8).map(Until::Gate));
        waits.extend([60, 120, 180].map(Until::Hour));
        waits.extend(near(world, spec.cell).into_iter().map(Until::Field));
        tries.extend(waits.into_iter().map(|until| PartSpec {
            kind: PartKind::HoldBar,
            config: Config::Hold(until),
            ..spec.clone()
        }));
    }
    let mut results = run(world, &tries);
    let count = |is_meant: &dyn Fn(&Outcome) -> bool| {
        results.iter().filter(|(_, outcome, _)| is_meant(outcome)).count()
    };
    println!(
        "  of {}: {} more bags, {} fewer bags, {} same bags and less energy",
        results.len(),
        count(&|outcome| outcome.delivered > plain.delivered),
        count(&|outcome| outcome.delivered < plain.delivered),
        count(&|outcome| outcome.delivered == plain.delivered && outcome.energy < plain.energy)
    );
    results.sort_by_key(|(_, outcome, _)| (Reverse(outcome.delivered), outcome.energy));
    for (index, outcome, peak) in results.iter().take(4).chain(results.last()) {
        let spec = &tries[*index];
        println!(
            "    {} energy {} peak {peak} profit {} {:?} at {},{} {:?}",
            outcome.delivered,
            outcome.energy,
            outcome.profit,
            spec.until().expect("it is a bar"),
            spec.cell.x,
            spec.cell.y,
            spec.dir
        );
    }
    if let Some((index, best, _)) = results.first()
        && left > 1
        && (Reverse(best.delivered), best.energy) < (Reverse(plain.delivered), plain.energy)
    {
        let mut next = world.clone();
        let place = vec![tries[*index].clone()];
        next.apply(Command::Edit { remove: Vec::new(), place }).expect("it was tried");
        look_at(&format!("  {name} with it"), &next, most, left - 1);
    }
}

/// Belts close by, which a bar can be tied to.
fn near(world: &World, cell: Cell) -> Vec<Cell> {
    let steps = (-2..=2).flat_map(|x| (-2..=2).map(move |y| Cell::new(cell.x + x, cell.y + y)));
    let has_belt =
        |at: &Cell| world.layout.part_at(*at).is_some_and(|part| part.spec.kind.is_belt());
    steps.filter(|at| *at != cell).filter(has_belt).step_by(3).collect()
}

fn run(world: &World, tries: &[PartSpec]) -> Vec<(usize, Outcome, u32)> {
    let (next, done) = (AtomicUsize::new(0), Mutex::new(Vec::new()));
    let work = || {
        loop {
            let index = next.fetch_add(1, Ordering::Relaxed);
            let Some(bar) = tries.get(index) else { return };
            let mut world = world.clone();
            let edit = Command::Edit { remove: Vec::new(), place: vec![bar.clone()] };
            if world.apply(edit).is_ok() {
                let (after, outcome) = evening::play(&world);
                done.lock().expect("nobody panicked").push((index, outcome, after.fuse.peak));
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
