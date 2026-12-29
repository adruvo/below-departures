//! What content.md of the plan calls W1 and W2, for every wish of the calendar: whoever builds a plain machine
//! misses it, and there are two different machines that fulfil it.
//!
//! `cases.json` says who wishes for what on which evening. `machines/` keeps the machines the bot has found,
//! packed; when a rule or an hour changes they are looked for again:
//!
//! ```text
//! cargo run --release -p prover --example wishes -- keep [EVENING|AIRPORT]
//! ```

use std::collections::{BTreeMap, BTreeSet};
use std::path::{Path, PathBuf};
use std::sync::Mutex;
use std::thread;

use miniz_oxide::inflate::decompress_to_vec;
use prover::evening;
use prover::wished::{Case, Kept};
use sim::content::Content;
use sim::evening::Letter;
use sim::part::{LEADS, PartSpec};
use sim::wish::Wish;

/// Seeds that take other parts for their stamps.
const SEEDS: u64 = 6;
/// Percent of the plans on target that miss the wish.
const MISSED: usize = 66;
/// For the wish to be together: a stranger missed it for nine days when it was as hard as the others.
const MISSED_TOGETHER: usize = 33;
const THREADS: usize = 4;

fn root(path: &str) -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR")).join(path)
}

fn file(path: &str) -> String {
    std::fs::read_to_string(root("../../content").join(path)).expect("content files exist")
}

fn content(airport: &str) -> Content {
    Content::read(airport, file).expect("content is valid")
}

fn cases() -> Vec<Case> {
    let text = std::fs::read_to_string(root("tests/wishes/cases.json")).expect("the cases exist");
    Case::read(&text, content).expect("the cases are valid")
}

/// Looks at all cases side by side and gives back what was wrong with them.
fn problems(look: impl Fn(&Case) -> Result<(), String> + Sync) -> Vec<String> {
    let next = Mutex::new(cases().into_iter());
    let problems = Mutex::new(Vec::new());
    let take = || next.lock().expect("nobody panics with it").next();
    thread::scope(|scope| {
        for _ in 0..THREADS {
            scope.spawn(|| {
                while let Some(case) = take() {
                    if let Err(why) = look(&case) {
                        let line = format!("{}: {why}", case.name());
                        problems.lock().expect("nobody panics with it").push(line);
                    }
                }
            });
        }
    });
    let mut problems = problems.into_inner().expect("nobody panics with it");
    problems.sort();
    problems
}

fn kept(case: &Case) -> Result<Vec<Kept>, String> {
    let path = root("tests/wishes/machines").join(format!("{}.bin", case.name()));
    let bytes = std::fs::read(path).map_err(|_| "no machine is known".to_owned())?;
    let text = decompress_to_vec(&bytes).map_err(|why| why.to_string())?;
    serde_json::from_slice(&text).map_err(|why| why.to_string())
}

#[test]
fn two_different_machines_fulfil_every_wish() {
    let problems = problems(|case| {
        let machines = kept(case)?;
        let names: BTreeSet<&str> = machines.iter().map(|one| one.name.as_str()).collect();
        if names.len() < if is_return(case) { 1 } else { 2 } {
            return Err(format!("only {names:?}"));
        }
        for machine in &machines {
            // Nobody can choose a head start that the panel does not offer.
            let is_offered = |part: &PartSpec| part.lead() == 0 || LEADS.contains(&part.lead());
            if !machine.place.iter().all(is_offered) {
                return Err(format!("{} sets a head start of its own", machine.name));
            }
            let trial = machine.play(case, content(&case.airport))?;
            if !trial.is_kept() {
                return Err(format!("{} does not do it any more: {trial:?}", machine.name));
            }
        }
        Ok(())
    });
    assert!(problems.is_empty(), "{}", problems.join("\n"));
}

#[test]
fn plain_machines_miss_the_wishes() {
    let problems = problems(|case| {
        if is_return(case) {
            return Ok(());
        }
        let share = case.share(|| content(&case.airport), SEEDS)?;
        println!("{}: missed by {} of {}", case.name(), share.missed, share.met);
        let is_fair = case.airport == "puddleton" && matches!(case.wish, Wish::Together { .. });
        let least = if is_fair { MISSED_TOGETHER } else { MISSED };
        let is_hard = share.met > 0 && share.missed * 100 >= share.met * least;
        if is_hard { Ok(()) } else { Err(format!("missed by {} of {}", share.missed, share.met)) }
    });
    assert!(problems.is_empty(), "{}", problems.join("\n"));
}

/// Whoever changes an hour in a calendar has to look for the machines again.
#[test]
fn the_calendars_ask_for_what_was_tried() {
    let cases = cases();
    for airport in evening::airports() {
        let calendar = content(airport).calendar.expect("it has a calendar");
        let mut wishes = 0;
        let plain = calendar.evenings.iter().map(|evening| (&evening.letter, None));
        let surprises = calendar.reserve.iter().flat_map(|card| {
            let letters = card.beside.iter().filter_map(|id| calendar.card(id));
            letters.map(|evening| (&evening.letter, Some(&card.id)))
        });
        for (letter, surprise) in plain.chain(surprises) {
            for (contract, wish, hours) in asked(letter) {
                wishes += 1;
                let same = |case: &&Case| {
                    let is_it = (&case.airport[..], &case.contract, &case.wish)
                        == (airport, contract, wish);
                    is_it && case.hours == hours && case.surprise.as_ref() == surprise
                };
                assert!(cases.iter().find(same).is_some(), "{contract}: {wish:?} was never tried");
            }
        }
        for (contract, again) in &calendar.again {
            for wish in again.wish.iter().chain(&again.or) {
                wishes += 1;
                let is_it = |case: &Case| {
                    is_return(case)
                        && (&case.airport[..], &case.contract, &case.wish)
                            == (airport, contract, wish)
                };
                assert!(cases.iter().any(is_it), "{contract} again: {wish:?} was never tried");
            }
        }
        let tried = cases.iter().filter(|case| case.airport == airport).count();
        assert_eq!(wishes, tried, "{airport}: wishes that nobody has");
    }
}

/// The steps of the panel are written down twice: for the player in GDScript, for the bots here.
#[test]
fn the_panel_offers_the_head_starts_of_the_bots() {
    let panel = include_str!("../../../../src/airport/lead.gd");
    let line = panel.lines().find(|line| line.starts_with("const SECONDS")).expect("the steps");
    let steps =
        line.split_once("= [").and_then(|(_, rest)| rest.split_once(']')).expect("a list").0;
    let steps: Vec<u32> = steps.split(", ").map(|step| step.parse().expect("a number")).collect();
    assert_eq!(steps, LEADS);
}

/// Whoever is in the hall on the evening of a wish when all went well: with one of the machines it can be
/// fulfilled beside all of them, with the parts one can have by then.
#[test]
fn every_wish_can_be_fulfilled_beside_whoever_was_dealt() {
    let problems = problems(|case| {
        if is_return(case) {
            return Ok(());
        }
        let machines = kept(case)?;
        for before in case.companies(&content(&case.airport)) {
            let does_it = |machine: &Kept| {
                let trial = machine.beside(&before).play(case, content(&case.airport));
                trial.is_ok_and(|trial| trial.met && trial.is_kept())
            };
            if !machines.iter().any(does_it) {
                return Err(format!("nobody has done it beside {before:?}"));
            }
        }
        Ok(())
    });
    assert!(problems.is_empty(), "{}", problems.join("\n"));
}

/// The wish of somebody who asks once more, `PR` and `AR` in the file. Nobody knows on which evening that is, so
/// one machine beside a few others has to be enough.
fn is_return(case: &Case) -> bool {
    case.evening.ends_with('R')
}

type Hours = BTreeMap<String, sim::evening::Hours>;

/// Every wish of a letter, with the hours the flights have when it is made.
fn asked(letter: &Letter) -> Vec<(&String, &sim::wish::Wish, Hours)> {
    let plain = letter.wishes.iter().map(|(contract, wish)| (contract, wish, letter.hours.clone()));
    let people = letter.people.iter().map(|person| {
        let hours = letter.hours.iter().chain(&person.hours);
        let hours = hours.map(|(code, hours)| (code.clone(), hours.clone())).collect();
        (&letter.contracts[0], &person.wish, hours)
    });
    plain.chain(people).collect()
}
