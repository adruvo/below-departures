//! A sign that waits until the way ahead is full. The best old answer in every case is the best one of
//! `examples/small_answers.rs`, which tries splitters and named flights at the same places.

use crate::{changed, delivered, night, slower};
use sim::part::PartKind;
use sim::world::World;

const EXPRESS: PartKind = PartKind::ExpressBelt;
const FAST: PartKind = PartKind::FastBelt;

/// Bags without a change, with the best old sign and with the new one.
fn compare(world: &World, old: &str, new: &str) -> (u32, u32, u32) {
    let all = (delivered(world), delivered(&changed(world, old)), delivered(&changed(world, new)));
    println!("{all:?}");
    all
}

fn is_best(world: &World, old: &str, new: &str) {
    let (plain, old, new) = compare(world, old, new);
    assert!(new > old && new > plain, "{plain} plain, {old} old, {new} new");
}

fn is_a_mistake(world: &World, old: &str, new: &str) {
    let (plain, old, new) = compare(world, old, new);
    assert!(new < old, "{plain} plain, {old} old, {new} new");
}

/// One of two scanners is gone. One flight leaves the other queue as soon as that stands.
#[test]
fn one_flight_gives_way_where_a_scanner_is_missing() {
    let world = changed(&night("old_harbour", 8), "take 4,1010\nput fast_belt 4,1010 east");
    let old = "belt fast_belt 3,1020 4,1020\nput splitter 2,1020 south left";
    let new = "put fast_belt 22,8 north\nput diverter 22,9 east left\nrule 22,9 flights TR full";
    is_best(&world, old, new);
}

/// The trunks have slower belts, and who comes to a jam changes over. No flight and no split does better there.
#[test]
fn two_trunks_help_each_other_out() {
    let world = slower(&night("costa_mirage", 10), EXPRESS, FAST);
    let old = "put diverter 25,7 north\nrule 25,7 flights SB";
    let new = "put diverter 25,7 north\nrule 25,7 full";
    is_best(&world, old, new);
}

#[test]
fn a_trunk_gives_way_in_front_of_the_gates() {
    let world = slower(&night("old_harbour", 10), EXPRESS, FAST);
    let old = "put splitter 8,18 north";
    let new = "put diverter 26,8 north left\nrule 26,8 full";
    is_best(&world, old, new);
}

/// The way ahead is never quite full, only always too slow. Whoever waits for a jam comes too late: a
/// flight that has a way of its own from the start brings more bags.
#[test]
fn a_flight_of_its_own_belt_beats_it_when_the_trunk_is_too_slow_all_day() {
    let world = slower(&night("dune_gate", 10), EXPRESS, FAST);
    let old = "put fast_belt 64,4 north\nput diverter 64,5 west\nrule 64,5 flights RU";
    let new = "put fast_belt 64,4 north\nput diverter 64,5 west\nrule 64,5 full";
    is_a_mistake(&world, old, new);
}

#[test]
fn an_even_split_beats_it_between_two_equal_ways() {
    let world = slower(&night("dune_gate", 10), EXPRESS, FAST);
    let old = "belt fast_belt 62,4 60,4\nput splitter 63,4 south";
    let new = "belt fast_belt 62,4 60,4\nput diverter 63,4 south\nrule 63,4 full";
    is_a_mistake(&world, old, new);
}

/// The side leads bags to gates that are not theirs.
#[test]
fn it_sends_bags_where_no_way_leads_on() {
    let world = slower(&night("aurora_north", 6), FAST, PartKind::Belt);
    let link = "put belt 12,13 east\nput belt 13,13 east";
    let old = format!("put splitter 11,13 south left\n{link}");
    let new = format!("put diverter 11,13 south left\nrule 11,13 full\n{link}");
    is_a_mistake(&world, &old, &new);
}
