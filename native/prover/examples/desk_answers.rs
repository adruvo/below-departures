//! Where a rebooking desk helps on a real day, and where it does harm: in the belt itself, beside it behind
//! a sign for late bags, and against the old way, a lost and found at the same place.
//! `cargo run --release -p prover --example desk_answers -- 40 fogmoor 5 8 11`

use std::sync::Mutex;
use std::sync::atomic::{AtomicUsize, Ordering};

use prover::evening::{self, Outcome};
use sim::Command;
use sim::event::Loss;
use sim::part::{PartKind, PartSpec};
use sim::rule::{Rule, Status};
use sim::shape::{BeltShape, belt_shape};
use sim::world::World;

const THREADS: usize = 4;

struct Try {
    what: &'static str,
    place: Vec<PartSpec>,
}

fn main() {
    let words: Vec<String> = std::env::args().skip(1).collect();
    let most: usize = words[0].parse().expect("a number of places");
    let airport = &words[1];
    for word in &words[2..] {
        let day = word.parse().expect("a day");
        let sells = |world| evening::selling(world, PartKind::RebookingDesk);
        let mut world = sells(evening::before(airport, day));
        world.books.money += 100_000;
        look_at(&format!("{airport} {day}"), &world, most);
        for (from, to) in
            [(PartKind::ExpressBelt, PartKind::FastBelt), (PartKind::FastBelt, PartKind::Belt)]
        {
            let place: Vec<PartSpec> = (world.layout.iter())
                .filter(|(_, part)| part.spec.kind == from)
                .map(|(_, part)| PartSpec { kind: to, ..part.spec.clone() })
                .collect();
            let mut other = world.clone();
            if !place.is_empty() && other.apply(Command::Edit { remove: Vec::new(), place }).is_ok()
            {
                look_at(&format!("{airport} {day} {from:?} as {to:?}"), &other, most);
            }
        }
        look_at(
            &format!("{airport} {day} unprepared"),
            &sells(evening::unprepared(airport, day)),
            most,
        );
    }
}

fn look_at(name: &str, world: &World, most: usize) {
    let (after, plain) = evening::play(world);
    let late = after.report().and_then(|report| report.losses.get(&Loss::Late)).unwrap_or(&0);
    println!(
        "{name}: {} of {}, {late} late, profit {}",
        plain.delivered, plain.planned, plain.profit
    );
    if *late == 0 {
        return;
    }
    let tries = tries(world, most);
    let results = run(world, &tries);
    for what in ["in the belt", "beside it", "lost and found"] {
        let mut mine: Vec<_> =
            results.iter().filter(|(index, ..)| tries[*index].what == what).collect();
        mine.sort_by_key(|(_, outcome, _)| std::cmp::Reverse(outcome.profit));
        let better = mine.iter().filter(|(_, other, _)| other.profit > plain.profit).count();
        let worse = mine.iter().filter(|(_, other, _)| other.profit < plain.profit).count();
        println!("  {what}: {better} help, {worse} harm, of {}", mine.len());
        for (index, outcome, rebooked) in mine.iter().take(2).chain(mine.last()) {
            let first = &tries[*index].place[0];
            println!(
                "    profit {} with {} and {rebooked} rebooked, met {}, at {},{} {:?}",
                outcome.profit,
                outcome.delivered,
                outcome.met,
                first.cell.x,
                first.cell.y,
                first.dir
            );
        }
    }
}

fn tries(world: &World, most: usize) -> Vec<Try> {
    let layout = &world.layout;
    let is_plain =
        |spec: &PartSpec| spec.kind.is_belt() && belt_shape(layout, spec) == BeltShape::Straight;
    let places = layout.sorted_where(is_plain);
    let step = places.len().div_ceil(most).max(1);
    let mut tries = Vec::new();
    for id in places.into_iter().step_by(step) {
        let PartSpec { kind, cell, dir, .. } = layout.part(id).spec;
        let desk = |at| PartSpec::new(PartKind::RebookingDesk, at, dir);
        tries.push(Try { what: "in the belt", place: vec![desk(cell)] });
        let late =
            PartSpec::new(PartKind::Diverter, cell, dir).with_rule(Rule::status(Status::Late));
        let side = late.exit_side().1;
        let found = PartSpec::new(PartKind::LostFound, cell.step(side), side);
        tries.push(Try { what: "lost and found", place: vec![late.clone(), found] });
        let row = cell.step(side);
        let mut place = vec![late, desk(row.offset(dir, 1))];
        place.push(PartSpec::new(kind, row, dir));
        place.push(PartSpec::new(kind, row.offset(dir, 3), dir));
        place.push(PartSpec::new(kind, row.offset(dir, 4), side.back()));
        tries.push(Try { what: "beside it", place });
    }
    tries
}

fn run(world: &World, tries: &[Try]) -> Vec<(usize, Outcome, u32)> {
    let (next, done) = (AtomicUsize::new(0), Mutex::new(Vec::new()));
    let work = || {
        loop {
            let index = next.fetch_add(1, Ordering::Relaxed);
            let Some(tried) = tries.get(index) else { return };
            let mut world = world.clone();
            world.books.money += 5_000;
            let edit = Command::Edit { remove: Vec::new(), place: tried.place.clone() };
            if world.apply(edit).is_ok() {
                let (after, outcome) = evening::play(&world);
                let losses = &after.report().expect("the day is over").losses;
                let rebooked = losses.get(&Loss::Rebooked).copied().unwrap_or(0);
                done.lock().expect("nobody panicked").push((index, outcome, rebooked));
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
