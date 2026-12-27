//! Runs that were played once and kept: whole careers, wild evenings and schedules. They hold the
//! rules still. Whoever moves code about sees here that no day ends in another way than before,
//! on every system the game is built for.
//!
//! `hashes.txt` has a line for every day of every run. When a rule is changed on purpose, the
//! days are written down again and the reason goes into docs/testing.md:
//!
//! ```text
//! cargo test --release -p prover --test recorded -- --ignored judge_again   same orders, new days
//! cargo test --release -p prover --test recorded -- --ignored play_again    new orders too
//! ```
//!
//! With `RUNS=schedule_` in the environment only the runs with such a name get new orders.

mod advice;
mod changed;
mod damage;
mod digest;
mod hands;
mod run;

use std::collections::BTreeMap;
use std::fs;
use std::path::{Path, PathBuf};
use std::sync::Mutex;
use std::thread;

use hands::PLAYED;
use run::Run;

/// Other work on the machine goes on beside the tests.
const HELPERS: usize = 4;

fn folder() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR")).join("tests/recorded")
}

fn file_of(name: &str) -> PathBuf {
    folder().join(format!("runs/{name}.run"))
}

/// Does the same for every run, a few at a time. The answers come in the order of the runs.
fn for_each<T: Send>(work: impl Fn(&'static str) -> T + Sync) -> BTreeMap<&'static str, T> {
    let left = Mutex::new(PLAYED.iter().map(|played| played.name).rev().collect::<Vec<_>>());
    let done = Mutex::new(BTreeMap::new());
    let next = || left.lock().expect("no helper gives up").pop();
    thread::scope(|scope| {
        for _ in 0..HELPERS {
            scope.spawn(|| {
                while let Some(name) = next() {
                    let answer = work(name);
                    done.lock().expect("no helper gives up").insert(name, answer);
                }
            });
        }
    });
    done.into_inner().expect("no helper gives up")
}

fn kept(name: &str) -> Run {
    let bytes = fs::read(file_of(name)).unwrap_or_else(|error| panic!("{name}: {error}"));
    Run::unpack(&bytes).unwrap_or_else(|| panic!("{name}: not a run"))
}

/// The first line says for which rules the days were played.
fn written() -> (u32, Vec<String>) {
    let text = fs::read_to_string(folder().join("hashes.txt")).expect("the hashes are there");
    let mut lines = text.lines().map(str::to_owned);
    let rules = lines.next().and_then(|line| line.strip_prefix("rules ")?.parse().ok());
    (rules.expect("it begins with the number of the rules"), lines.collect())
}

fn write_down(days: BTreeMap<&str, Vec<String>>, has_new_orders: bool) {
    let days: Vec<String> = days.into_values().flatten().collect();
    let (rules, before) = written();
    // What the game says about a day may change without making it another one.
    let outcome = |line: &String| line.split(" words ").next().map(str::to_owned);
    let is_same = before.iter().map(outcome).eq(days.iter().map(outcome));
    assert!(
        is_same || has_new_orders || rules != sim::RULES,
        "the same orders give another day: raise sim::RULES, or old scores of a day look false"
    );
    let text = format!("rules {}\n{}\n", sim::RULES, days.join("\n"));
    fs::write(folder().join("hashes.txt"), text).expect("the folder is there");
}

#[test]
fn every_day_ends_as_it_did_when_it_was_recorded() {
    let (rules, written) = written();
    assert_eq!(rules, sim::RULES, "judge the days again for these rules");
    let now = for_each(|name| kept(name).days(name));
    let mut wrong = Vec::new();
    for (name, days) in &now {
        let mut then = written.iter().filter(|line| line.split(' ').next() == Some(name));
        let first = days.iter().map(Some).chain([None]).find_map(|day| {
            let then = then.next();
            (then != day).then(|| format!("was {then:?}\nnow {day:?}"))
        });
        wrong.extend(first);
    }
    assert!(wrong.is_empty(), "the first other day of each run:\n{}", wrong.join("\n"));
}

#[test]
#[ignore = "writes hashes.txt"]
fn judge_again() {
    write_down(for_each(|name| kept(name).days(name)), false);
}

#[test]
#[ignore = "writes runs and hashes.txt"]
fn play_again() {
    // Names or beginnings of names with a comma between them, all runs without any.
    let only = std::env::var("RUNS").unwrap_or_default();
    let days = for_each(|name| {
        if !only.split(',').any(|only| name.starts_with(only)) {
            return kept(name).days(name);
        }
        let played = PLAYED.iter().find(|played| played.name == name).expect("it is in the list");
        let run = played.play();
        fs::write(file_of(name), run.pack()).expect("the folder is there");
        run.days(name)
    });
    write_down(days, true);
}
