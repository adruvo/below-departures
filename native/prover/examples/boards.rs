//! Looks for the best machines on boards of the Model Room and keeps them in `content/answers.json`.
//!
//! ```text
//! cargo run --release -p prover --example boards -- short_belts,knot            what is known
//! cargo run --release -p prover --example boards -- short_belts tries=20000     look for better ones
//! cargo run --release -p prover --example boards -- short_belts tries=20000 keep       and write them down
//! cargo run --release -p prover --example boards -- short_belts fresh keep      forget the answers first
//! cargo run --release -p prover --example boards -- red_lamp built=machine.txt  parts for a repair board
//! ```
//!
//! It begins with the answers there are and with the machines in `prover/tests/boards/machines/<board>.txt`, written
//! as in [`prover::orders`].

use std::path::{Path, PathBuf};
use std::sync::Mutex;

use prover::boards::answers::{Answer, Answers};
use prover::boards::front::{best, front, ideas, worth_keeping};
use prover::boards::search::{Aim, Found, improve};
use prover::boards::steps::steps;
use prover::boards::table::{Machine, Table, ideas_in, machine_of};
use prover::picture;
use sim::Command;
use sim::part::{Config, PartKind, PartSpec};

const THREADS: usize = 4;

fn main() {
    let words: Vec<String> = std::env::args().skip(1).collect();
    let option = |name: &str| words.iter().find_map(|word| word.strip_prefix(name));
    if let Some(path) = option("built=") {
        return print_parts(&words[0], path);
    }
    let tries: u32 = option("tries=").and_then(|tries| tries.parse().ok()).unwrap_or(0);
    let is_fresh = words.iter().any(|word| word == "fresh");
    for id in words[0].split(',') {
        let mut answers = read_answers();
        let old = answers.remove(id).filter(|_| !is_fresh).unwrap_or_default();
        let kept = look(id, old, tries);
        if words.iter().any(|word| word == "keep") {
            answers.insert(id.to_owned(), kept);
            let text = serde_json::to_string_pretty(&answers).expect("plain data");
            std::fs::write(content().join("answers.json"), text + "\n").expect("content is there");
        }
    }
}

fn content() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR")).join("../../content")
}

fn read_answers() -> Answers {
    let text = std::fs::read_to_string(content().join("answers.json")).unwrap_or_default();
    serde_json::from_str(&text).unwrap_or_default()
}

/// The parts a player would have laid, as the file of a repair board wants them.
fn print_parts(id: &str, path: &str) {
    let table = Table::read(&content(), id).unwrap_or_else(|error| panic!("{id}: {error}"));
    let text = std::fs::read_to_string(path).expect("there is a machine");
    let machine = table.follow(&text).unwrap_or_else(|error| panic!("{error}"));
    println!("{}", serde_json::to_string(&machine.parts).expect("plain data"));
}

fn look(id: &str, old: Vec<Answer>, tries: u32) -> Vec<Answer> {
    let table = Table::read(&content(), id).unwrap_or_else(|error| panic!("{id}: {error}"));
    println!("\n== {id}\n{}", picture::draw(&table.empty, &fixed(&table)));
    let first = machine_of(&table.empty);
    if !first.parts.is_empty() {
        println!("as it stands: {:?}", table.play(&first));
        tell(&table, &first);
    }
    let mut firsts = vec![first.clone()];
    let path =
        Path::new(env!("CARGO_MANIFEST_DIR")).join(format!("tests/boards/machines/{id}.txt"));
    for (name, orders) in ideas_in(&std::fs::read_to_string(path).unwrap_or_default()) {
        match table.follow(&orders) {
            Ok(machine) => {
                let outcome = table.play(&machine);
                println!("by hand, {name}: {outcome:?}");
                if !outcome.is_ok_and(|outcome| outcome.is_solved) {
                    draw(&table, &machine);
                    tell(&table, &machine);
                }
                firsts.push(machine);
            }
            Err(error) => println!("by hand, {name}: cannot be built, {error}"),
        }
    }
    firsts.extend(old.iter().filter_map(|answer| answer.machine(&table)));
    let solved = |machine: &Machine| {
        let outcome = table.play(machine).ok().filter(|outcome| outcome.is_solved)?;
        Some(Found { machine: machine.clone(), outcome })
    };
    let mut all: Vec<Found> = firsts.iter().filter_map(solved).collect();
    if tries > 0 {
        all.extend(search(&table, &firsts, tries));
    }
    let all = front(all);
    let kept = worth_keeping(&all, &first.parts);
    println!("front {:?}", all.iter().map(|found| found.outcome.numbers).collect::<Vec<_>>());
    println!("ideas {}", ideas(&all, &first.parts));
    for found in &kept {
        let is_best =
            |aim: &&Aim| best(&all, **aim).is_some_and(|best| best.outcome == found.outcome);
        let aims: Vec<&Aim> = Aim::ALL.iter().filter(is_best).collect();
        let work = steps(&found.machine, &first.parts);
        println!("{:?} {aims:?} {work} steps", found.outcome.numbers);
        draw(&table, &found.machine);
    }
    kept.iter().filter_map(|found| Answer::of(&table, found)).collect()
}

/// Every aim from every machine, a few at a time.
fn search(table: &Table, firsts: &[Machine], tries: u32) -> Vec<Found> {
    let jobs = Aim::ALL.iter().flat_map(|aim| (0..firsts.len().max(4)).map(move |at| (*aim, at)));
    let jobs = Mutex::new(jobs.collect::<Vec<_>>());
    let found = Mutex::new(Vec::new());
    std::thread::scope(|scope| {
        for _ in 0..THREADS {
            scope.spawn(|| {
                loop {
                    let Some((aim, at)) = jobs.lock().expect("no bot breaks down").pop() else {
                        break;
                    };
                    let better = improve(table, &firsts[at % firsts.len()], aim, tries, at as u64);
                    found.lock().expect("no bot breaks down").extend(better);
                }
            });
        }
    });
    found.into_inner().expect("no bot breaks down")
}

/// Why bags were lost.
fn tell(table: &Table, machine: &Machine) {
    let Ok(mut world) = table.with(machine) else { return };
    if world.apply(Command::OpenDay).is_ok() {
        world.run_until(u32::MAX);
        let report = world.report().expect("it is evening");
        println!("   {:?}", report.losses);
        report.damages.iter().take(4).for_each(|damage| println!("   {damage:?}"));
    }
}

fn fixed(table: &Table) -> Vec<PartSpec> {
    table.empty.layout.iter().map(|(_, part)| part.spec.clone()).collect()
}

fn draw(table: &Table, machine: &Machine) {
    let mut all = fixed(table);
    all.retain(|spec| spec.kind.is_fixed());
    all.extend(machine.parts.clone());
    println!("{}", picture::draw(&table.empty, &all));
    for part in machine.parts.iter().filter(|part| !part.kind.is_belt()) {
        let PartSpec { kind, cell, dir, .. } = part;
        let config = match &part.config {
            Config::None => String::new(),
            config => format!("{config:?}"),
        };
        println!(
            "   {kind:?} {},{} {dir:?} {} {config}",
            cell.x,
            cell.y,
            if part.mirror { "left" } else { "" }
        );
    }
    let count = |kind| machine.parts.iter().filter(|part| part.kind == kind).count();
    let belts = [PartKind::Belt, PartKind::FastBelt, PartKind::ExpressBelt].map(count);
    println!("   belts {belts:?} gates {:?}", machine.gates);
}
