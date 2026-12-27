//! What the telephone and the people on shift are worth: on many recorded evenings every answer and every
//! person is tried, and the last lines say how often each was the best.
//!
//! ```text
//! cargo run --release -p prover --example decisions -- calls|people AIRPORT FIRST LAST
//! ```

use std::collections::BTreeMap;

use prover::asked::{self, Way};
use prover::evening;

const CALLS: [&str; 5] = ["phone_test", "captain", "best_man", "early_ship", "ice_cart"];
const PEOPLE: [&str; 5] = ["bo_larkin", "ines_vidal", "gustav_rehn", "harold", "mrs_pell"];
/// Percent of the bags for which the machine was built.
const CROWDS: [u32; 5] = [100, 130, 160, 200, 250];
const RINGS: [u32; 5] = [60, 90, 120, 150, 180];

fn main() {
    let words: Vec<String> = std::env::args().skip(1).collect();
    let (what, airport) = (words[0].as_str(), words[1].as_str());
    let day = |at: usize| words[at].parse::<u32>().expect("a day");
    let mut best = BTreeMap::<(String, String), u32>::new();
    for day in day(2)..=day(3) {
        let night = evening::before(airport, day);
        for name in CROWDS {
            let night = &asked::with_bags(&night, name);
            if what == "people" {
                let ways = asked::calls(night, &PEOPLE);
                println!("{airport} {day} {name}: {}", line(&ways));
                count(&mut best, "people", &ways);
                continue;
            }
            for (call, at) in CALLS.iter().flat_map(|call| RINGS.map(|at| (call, at))) {
                let ways = asked::answers(night, call, at);
                if ways.len() > 1 {
                    println!("{airport} {day} {name} {call} {at}: {}", line(&ways));
                    count(&mut best, call, &ways);
                }
            }
        }
    }
    for ((what, choice), times) in best {
        println!("best {what} {choice}: {times}");
    }
}

fn count(best: &mut BTreeMap<(String, String), u32>, what: &str, ways: &[Way]) {
    let most = ways.iter().rev().max_by_key(|way| way.money).map(|way| way.choice.clone());
    if let Some(choice) = most {
        *best.entry((what.into(), choice)).or_default() += 1;
    }
}

fn line(ways: &[Way]) -> String {
    let show = |way: &Way| format!("{} {} ({})", way.choice, way.money, way.delivered);
    ways.iter().map(show).collect::<Vec<_>>().join(", ")
}
