//! What wishes ask of a machine, measured: how many plans of the bot reach the target and miss the wish, and
//! which machines fulfil it.
//!
//! ```text
//! cargo run --release -p prover --example wishes -- plans [EVENING|AIRPORT]
//! cargo run --release -p prover --example wishes -- machines [EVENING|AIRPORT] [draw]
//! cargo run --release -p prover --example wishes -- keep [EVENING|AIRPORT|CASE,CASE]
//! cargo run --release -p prover --example wishes -- seconds=20,25,30 A4
//! cargo run --release -p prover --example wishes -- fair [EVENING|AIRPORT]
//! ```
//! The last one looks for a machine beside every company a calendar deals, and adds what it finds. The third writes the machines down for `tests/wishes`, the fourth tries other numbers for a wish.

use std::collections::BTreeMap;
use std::path::{Path, PathBuf};
use std::sync::Mutex;

use miniz_oxide::deflate::compress_to_vec;
use miniz_oxide::inflate::decompress_to_vec;
use prover::picture;
use prover::wished::{Case, Company, Kept, Trial};
use serde_json::Value;
use sim::content::Content;

const THREADS: usize = 4;
const SEEDS: u64 = 6;
/// For a company beside which the first machines failed.
const MANY_SEEDS: u64 = 30;
const ENOUGH: usize = 2;
const FEW: usize = 2;

fn main() {
    let words: Vec<String> = std::env::args().skip(1).collect();
    let mode = words.first().map_or("plans", String::as_str);
    let only = words.get(1).map_or("", String::as_str);
    let draws = words.iter().any(|word| word == "draw");
    let file = Path::new(env!("CARGO_MANIFEST_DIR")).join("tests/wishes/cases.json");
    let text = std::fs::read_to_string(file).expect("the cases exist");
    let mut cases = Case::read(&text, content).expect("the cases are valid");
    // Names of single cases may follow each other, with commas.
    let is_named = |case: &Case| only.split(',').any(|name| name == case.name());
    cases.retain(|case| case.evening == only || case.airport.starts_with(only) || is_named(case));
    let next = Mutex::new(cases.into_iter());
    std::thread::scope(|scope| {
        for _ in 0..THREADS {
            scope.spawn(|| {
                while let Some(case) = next.lock().ok().and_then(|mut cases| cases.next()) {
                    match mode.split_once('=') {
                        Some((key, values)) => {
                            values.split(',').for_each(|value| other_number(&case, key, value));
                        }
                        None if mode == "fair" => fair(&case),
                        None if mode == "machines" || mode == "keep" => {
                            machines(&case, draws, mode == "keep");
                        }
                        None => println!("{}", plans(&case)),
                    }
                }
            });
        }
    });
}

fn title(case: &Case) -> String {
    let wish = format!("{:?}", case.wish);
    format!("{:3} {:15} {:12}", case.evening, case.contract, wish.split(' ').next().unwrap_or(""))
}

/// How many plans on target miss the wish, how far the kinds of machines came, and why it broke.
fn plans(case: &Case) -> String {
    let (mut met, mut missed) = (0, 0);
    let mut kept: BTreeMap<String, Vec<u32>> = BTreeMap::new();
    let mut slips: BTreeMap<String, u32> = BTreeMap::new();
    for seed in 1..=SEEDS {
        let evening = match case.evening(content(&case.airport), Company::All, seed) {
            Ok(evening) => evening,
            Err(why) => return format!("{} {why}", title(case)),
        };
        let trials = evening.reference().into_iter().filter(|(_, _, trial)| trial.met);
        for (idea, _, trial) in trials {
            met += 1;
            missed += u32::from(!trial.is_kept());
            kept.entry(format!("{idea:?}")).or_default().push(trial.wish.kept);
            let slip = trial.wish.first.map(|first| format!("{:?}", first.slip));
            *slips.entry(slip.unwrap_or_else(|| "kept".into())).or_default() += 1;
        }
    }
    kept.values_mut().for_each(|kept| kept.sort_unstable());
    let share = missed * 100 / met.max(1);
    format!("{} missed by {missed} of {met}, {share}% {slips:?} {kept:?}", title(case))
}

fn machines(case: &Case, draws: bool, keeps: bool) {
    let mut names: Vec<&str> = Vec::new();
    let mut kept: Vec<Kept> = Vec::new();
    // Who asks once more is content with one, see `tests/wishes`.
    let few = if case.evening.ends_with('R') { 1 } else { FEW };
    let companies = [Company::All, Company::Tonight, Company::Nobody];
    let tries = companies.into_iter().flat_map(|one| (1..=SEEDS).map(move |seed| (one, seed)));
    for (company, seed) in tries {
        if names.len() >= few {
            break;
        }
        let evening = match case.evening(content(&case.airport), company, seed) {
            Ok(evening) => evening,
            Err(why) => return println!("{} {why}", title(case)),
        };
        for found in evening.machines(few) {
            let Trial { others: (met, of), wish, .. } = found.trial;
            if names.contains(&found.name) {
                continue;
            }
            names.push(found.name);
            kept.push(Kept::of(&found, &evening.world.content, company, seed));
            let (kept, all, parts) = (wish.kept, wish.of, found.place.len());
            let what = format!("{kept}/{all}, {parts} parts, others {met}/{of}");
            println!("{} {company:?}: {} ({what})", title(case), found.name);
            if draws {
                println!("{}", picture::draw(&evening.world, &found.place));
            }
        }
    }
    println!("{} {} machines", title(case), names.len());
    if keeps && !kept.is_empty() {
        write(case, &kept);
    }
}

fn fair(case: &Case) {
    let mut kept = known(case);
    let here = || content(&case.airport);
    let companies = case.companies(&here());
    println!("{} {} companies, {} machines", title(case), companies.len(), kept.len());
    for before in companies {
        let does_it = |machine: &Kept| {
            let trial = machine.beside(&before).play(case, here());
            trial.is_ok_and(|trial| trial.met && trial.is_kept())
        };
        if kept.iter().any(does_it) {
            continue;
        }
        let dealt = Case { before: before.clone(), ..case.clone() };
        let found = (1..=MANY_SEEDS).find_map(|seed| {
            let evening = dealt.evening(here(), Company::All, seed).ok()?;
            let found = evening.machines(ENOUGH).into_iter().find(|found| found.trial.met)?;
            Some(Kept::of(&found, &evening.world.content, Company::All, seed).beside(&before))
        });
        let name = found.as_ref().map_or("NOBODY", |found| found.name.as_str());
        println!("{} {name}: {before:?}", title(case));
        kept.extend(found);
    }
    write(case, &kept);
}

fn path(case: &Case) -> PathBuf {
    let folder = Path::new(env!("CARGO_MANIFEST_DIR")).join("tests/wishes/machines");
    folder.join(format!("{}.bin", case.name()))
}

fn known(case: &Case) -> Vec<Kept> {
    let Ok(bytes) = std::fs::read(path(case)) else { return Vec::new() };
    let text = decompress_to_vec(&bytes).expect("a packed file");
    serde_json::from_slice(&text).expect("machines")
}

fn write(case: &Case, kept: &[Kept]) {
    let text = serde_json::to_vec(kept).expect("machines are plain data");
    std::fs::write(path(case), compress_to_vec(&text, 9)).expect("the folder is there");
}

fn other_number(case: &Case, key: &str, value: &str) {
    let mut wish = serde_json::to_value(&case.wish).expect("a wish is plain data");
    wish[key] = serde_json::from_str::<Value>(value).expect("a number");
    match serde_json::from_value(wish) {
        Ok(wish) => println!("{key}={value} {}", plans(&Case { wish, ..case.clone() })),
        Err(why) => println!("{} {why}", title(case)),
    }
}

fn content(airport: &str) -> Content {
    let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../content");
    let read = |path: &str| std::fs::read_to_string(root.join(path)).expect("content files exist");
    Content::read(airport, read).expect("content is valid")
}
