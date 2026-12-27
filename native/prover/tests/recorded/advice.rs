//! Whether the advice of the evening helps on days that were really played.

use prover::advised::{self, Said};

use crate::hands::PLAYED;
use crate::kept;

fn said_in(names: &[&str]) -> Vec<Said> {
    let mut all = Vec::new();
    for name in names {
        kept(name).evenings(name, |world| all.extend(advised::of_evening(world)));
    }
    all
}

/// Words that nobody had tried helped on some of these evenings. An advice helps, or there is none.
#[test]
fn an_advice_brings_more_bags() {
    let all = said_in(&["career_puddleton", "career_alpine_halt"]);
    println!("{}", advised::sum_up(&all));
    all.iter().for_each(|said| assert!(said.is_true(), "{said}"));
}

/// The numbers for docs/testing.md.
#[test]
#[ignore = "takes minutes"]
fn over_every_recorded_day() {
    let names: Vec<&str> = PLAYED.iter().map(|played| played.name).collect();
    let all = said_in(&names);
    println!("advice: {}", advised::sum_up(&all));
    all.iter().for_each(|said| assert!(said.is_true(), "{said}"));
}
