//! An order costs nothing and saves no bag. It is for those who are asked for one: the wishes of the calendars, on
//! every machine with towers the bot builds without having heard of them. `asked.json` has two more that no letter
//! of Dune Gate writes today, on two evenings of it.

use std::path::Path;

use prover::wished::{Case, Company};
use sim::arrival::{Novelty, Setting};
use sim::bag::BagKind::{Box, Cabin};
use sim::content::Content;
use sim::order::Order::{self, First, Last};
use sim::part::{Config, PartKind, PartSpec};

const LETTERS: &str = "tests/wishes/cases.json";
const MORE: &str = "tests/parts/asked.json";

fn file(path: &str) -> String {
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    std::fs::read_to_string(root.join(path)).expect("the file is there")
}

fn content(airport: &str) -> Content {
    let read = |path: &str| file(&format!("../../content/{path}"));
    let mut content = Content::read(airport, read).expect("content is valid");
    content.airport.arrives.insert(Novelty::Setting(Setting::KeepOrder), 1);
    content
}

/// Of the machines that bring their contract its percent: how many fulfil the wish as they are, and with
/// each of the orders in all towers.
fn kept(from: &str, name: &str, orders: [Order; 2]) -> (usize, usize, [usize; 2]) {
    let cases = Case::read(&file(from), content).expect("they are valid");
    let case = cases.iter().find(|case| case.name() == name).expect("somebody wishes for it");
    let evening =
        case.evening(content(&case.airport), Company::Nobody, 1).expect("it is an evening");
    let is_tower = |part: &PartSpec| part.kind == PartKind::Tower;
    let (mut met, mut before, mut after) = (0, 0, [0; 2]);
    for (_, place, trial) in evening.reference() {
        if !trial.met || !place.iter().any(is_tower) {
            continue;
        }
        met += 1;
        before += usize::from(trial.is_kept());
        for (order, count) in orders.into_iter().zip(&mut after) {
            let mut place = place.clone();
            for tower in place.iter_mut().filter(|part| is_tower(part)) {
                tower.config = Config::Order { lead: tower.lead(), order };
            }
            let is_kept = evening.play(place).is_some_and(|trial| trial.met && trial.is_kept());
            *count += usize::from(is_kept);
        }
    }
    println!("{name}: {met} machines, {before} as they are, {after:?} with {orders:?}");
    (met, before, after)
}

/// The right order does it in most halls, the wrong one in none.
fn asks_for(from: &str, name: &str, right: Order, wrong: Order) {
    let (met, before, [with, against]) = kept(from, name, [right, wrong]);
    assert!(before == 0 && against == 0 && with * 2 > met, "{with} of {met}, {before}, {against}");
}

#[test]
fn boxes_of_the_wedding_go_last() {
    asks_for(LETTERS, "C5_big_wedding_last_in", Last(Box), First(Box));
}

#[test]
fn cabin_bags_of_the_lantern_go_last() {
    asks_for(MORE, "D7_brass_lantern_last_in", Last(Cabin), First(Cabin));
}

#[test]
fn boxes_of_the_bazaar_go_first() {
    asks_for(MORE, "D8_night_bazaar_first_in", First(Box), Last(Box));
}
