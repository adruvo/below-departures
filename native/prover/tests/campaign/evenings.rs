//! Evenings of a real career, and what the page said about them. Each case is an airport as one
//! player had built it, with the mistakes that player made. The page has to name what happened, and
//! whoever does literally what it says must have more bags on time the next evening.
//!
//! The cases were cut out of saves with the example `evenings`. They bring the airports of that time
//! with them, so a change of the balance does not touch them.

use std::path::{Path, PathBuf};
use std::sync::Arc;

use prover::orders;
use sim::Command;
use sim::cause::{Cause, Damage};
use sim::content::Content;
use sim::save::Save;
use sim::share::Shared;
use sim::world::{Time, World};

/// Fewer bags than this are not worth a headline.
const FEW: u32 = 12;

/// One cause as it is told: the place, whose bags, and the repair as a player would do it.
struct Told {
    cause: Cause,
    place: (i16, i16),
    flights: &'static [&'static str],
    repair: &'static str,
}

const fn told(
    cause: Cause,
    place: (i16, i16),
    flights: &'static [&'static str],
    repair: &'static str,
) -> Told {
    Told { cause, place, flights, repair }
}

/// Told as well, but what helps against it is shown on another evening.
const SEEN: &str = "";

fn folder() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR")).join("tests/cases")
}

/// The catalog of that time knows no part that was invented later. Nobody had one, but every part needs
/// its entry, so it gets the one of today.
fn with_new_parts(old: &str) -> String {
    type Catalog = serde_json::Map<String, serde_json::Value>;
    let mut all: Catalog =
        serde_json::from_str(include_str!("../../../../content/parts.json")).expect("it is JSON");
    let of_that_time: Catalog = serde_json::from_str(old).expect("it is JSON");
    all.extend(of_that_time);
    serde_json::Value::Object(all).to_string()
}

fn world(case: &str) -> World {
    opened(case, Time::Day)
}

/// The case before the door was opened: the code is copied at night.
fn night_before(case: &str) -> World {
    opened(case, Time::Night)
}

fn opened(case: &str, time: Time) -> World {
    let read = |path: PathBuf| std::fs::read_to_string(path).expect("the case is there");
    let text = read(folder().join(format!("{case}.json")));
    let old = folder().join("content");
    let file: serde_json::Value = serde_json::from_str(&text).expect("saves are JSON");
    let airport = file["airport"].as_str().expect("it says where it is from");
    let content = Content::read(airport, |path| match path {
        "parts.json" => with_new_parts(&read(old.join(path))),
        // There was no shelf yet.
        "keepsakes.json" => "{}".to_owned(),
        _ => read(old.join(path)),
    });
    let content = content.expect("it was valid once");
    let save = Save::read(&content, &text).expect("the game wrote it");
    let world = World::load(Arc::new(content), Save { time, ..save }).expect("old saves load");
    assert_eq!(world.settled, None, "{case} is as it was saved");
    world
}

fn evening(mut world: World) -> (u32, Vec<Damage>) {
    world.run_until(u32::MAX);
    let report = world.report().expect("the day is over");
    (report.delivered, report.damages.clone())
}

fn check(case: &str, truth: &[Told]) {
    let start = world(case);
    let (before, damages) = evening(start.clone());
    let code = |id: &u8| start.content.airport.flights[usize::from(*id)].code.as_str();
    for damage in damages.iter().filter(|damage| damage.bags >= FEW) {
        let is_known = |told: &Told| {
            (told.cause, told.place) == (damage.why.cause, damage.why.place.into())
                && told.flights.iter().copied().eq(damage.why.flights.iter().map(code))
        };
        assert!(truth.iter().any(is_known), "{case}: nobody expects {damage:?}");
    }
    for told in truth {
        let is_same = |damage: &&Damage| {
            (told.cause, told.place) == (damage.why.cause, damage.why.place.into())
        };
        let damage = damages.iter().find(is_same);
        assert!(damage.is_some(), "{case}: {:?} is missing in {damages:#?}", told.cause);
        if told.repair == SEEN {
            continue;
        }
        let mut mended = start.clone();
        if let Err(refused) = orders::follow(&mut mended, told.repair) {
            panic!("{case}: {refused:?}");
        }
        let (after, left) = evening(mended);
        assert!(
            after > before,
            "{case}: {:?} at {:?} was mended, and {after} of {before} bags are on time: {left:#?}",
            told.cause,
            told.place
        );
    }
}

#[test]
fn early_bags_in_front_of_a_shut_gate_block_the_main_belt() {
    // Room to wait on the stretch that only leads to that gate.
    let bend = "take 8,4
                belt belt 8,4 2,4 2,3 8,3";
    check("puddleton_3", &[told(Cause::ShutGate, (8, 0), &["EB"], bend)]);
    let bend = "take 16,4
                belt belt 16,4 22,4 22,3 16,3";
    check("puddleton_7", &[told(Cause::ShutGate, (16, 0), &["CM"], bend)]);
}

#[test]
fn a_store_that_is_too_small_for_the_first_bags() {
    let second = "take 9,4
                  belt belt 9,4 9,3 15,3 15,2 8,2
                  put store 10,3 east";
    let bend = "take 24,4
                belt belt 24,4 18,4 18,3 24,3";
    check(
        "puddleton_5",
        &[
            told(Cause::RackFull, (14, 4), &["EB"], second),
            told(Cause::ShutGate, (24, 0), &["BB"], bend),
        ],
    );
}

#[test]
fn a_belt_that_lost_its_way_on_when_another_one_was_drawn_over_it() {
    let across = "belt belt 17,5 19,5";
    let store = "put reader 10,14 east
                 put store 26,13 north";
    check(
        "puddleton_8",
        &[
            told(Cause::NoCrossing, (18, 5), &["BB"], across),
            told(Cause::TooEarly, (24, 0), &["CM"], store),
            told(Cause::ShutGate, (16, 0), &["CN"], SEEN),
        ],
    );
    check(
        "puddleton_9",
        &[
            told(Cause::NoCrossing, (18, 5), &["BB"], across),
            told(Cause::NoExit, (8, 5), &["EM"], "add 8,5 EM"),
            told(Cause::GateCut, (16, 0), &["EN"], "gate EN 3"),
            told(Cause::TooEarly, (24, 0), &["CM"], SEEN),
        ],
    );
}

#[test]
fn a_way_that_is_too_long_and_belts_that_are_too_slow_for_one_flight() {
    let shorter = "take 2,15
                   belt belt 2,15 4,15";
    check(
        "puddleton_11",
        &[
            told(Cause::LongWay, (0, 15), &["GF", "EN"], shorter),
            told(Cause::TooSlow, (1, 5), &["EM"], SEEN),
        ],
    );
    let faster = "belt fast_belt 0,5 10,5 10,7 2,7 2,12
                  belt fast_belt 20,12 20,9 4,9 4,8 5,8
                  belt fast_belt 15,8 18,8 18,2 16,2 16,0";
    check("puddleton_12", &[told(Cause::TooSlow, (1, 5), &["EM"], faster)]);
}

#[test]
fn a_gate_that_has_belts_but_none_from_this_hall() {
    check(
        "puddleton_13",
        &[
            told(Cause::GateCut, (24, 0), &["LC"], "gate LC 4"),
            told(Cause::TooSlow, (1, 5), &["EM"], SEEN),
        ],
    );
}

#[test]
fn stores_that_nobody_reads_for() {
    check(
        "puddleton_14",
        &[
            told(Cause::NotRead, (32, 7), &["SC", "DD", "LC"], "put reader 3,13 east"),
            told(Cause::TooSlow, (1, 5), &["EM"], SEEN),
        ],
    );
}

#[test]
fn a_store_that_two_flights_share() {
    let own = "put diverter 31,13 east left
               belt belt 31,12 31,1 32,1
               put store 31,11 north
               put store 31,6 north
               rule 31,13 flights DD";
    let store = "take 8,4
                 belt belt 8,4 6,4 6,3 2,3 2,1 7,1 8,1
                 put store 3,1 east";
    let faster = "belt fast_belt 0,5 10,5 10,7 2,7 2,12
                  belt fast_belt 20,12 20,9 4,9 4,8 5,8
                  belt fast_belt 15,8 18,8 18,2 16,2 16,0";
    check(
        "puddleton_15",
        &[
            told(Cause::RackMixed, (32, 7), &["DD"], own),
            told(Cause::TooEarly, (8, 0), &["ST"], store),
            told(Cause::TooSlow, (1, 5), &["EM"], faster),
        ],
    );
}

/// The player had set more and more seconds here, day after day, because the page said so.
#[test]
fn six_stores_that_are_still_not_enough() {
    let more = "take 32,12
                belt belt 32,13 38,13 38,12 32,12 32,8
                put store 33,13 east
                put store 37,12 west";
    check(
        "puddleton_16",
        &[
            told(Cause::RackFull, (32, 12), &["DD"], more),
            told(Cause::TooSlow, (1, 5), &["EM"], SEEN),
        ],
    );
}

#[test]
fn a_hole_in_the_belt() {
    check(
        "puddleton_17",
        &[
            told(Cause::DeadEnd, (24, 12), &["BB"], "belt belt 23,12 24,12 24,11"),
            told(Cause::RackFull, (32, 12), &["DD"], SEEN),
        ],
    );
}

#[test]
fn a_whole_hall_on_one_plain_belt() {
    let faster = "belt fast_belt 0,5 24,5 24,3";
    check(
        "puddleton_18",
        &[
            told(Cause::TooSlow, (0, 5), &["ST", "BB"], faster),
            told(Cause::RackFull, (32, 12), &["DD"], SEEN),
        ],
    );
}

#[test]
fn a_belt_behind_the_second_look_that_joins_behind_the_reader() {
    let reader = "put reader 11,6 east";
    check(
        "alpine_1",
        &[
            told(Cause::NotRead, (30, 6), &["CH"], reader),
            told(Cause::NotRead, (22, 6), &["SL"], reader),
        ],
    );
    check(
        "alpine_2",
        &[
            told(Cause::NoExit, (30, 6), &["HU"], "add 30,6 HU"),
            told(Cause::NotRead, (30, 6), &["CH"], reader),
            told(Cause::NotRead, (22, 6), &["SL"], reader),
            told(Cause::NotRead, (14, 6), &["EW"], reader),
        ],
    );
}

#[test]
fn a_scanner_that_all_halls_share() {
    let second = "belt belt 3,6 3,1 10,1 10,6
                  put splitter 3,6 east left
                  put scanner 4,1 east
                  belt belt 5,4 5,5 9,5 9,4 10,4
                  put second_look 5,2 south";
    let all = &["EW", "SL", "CH", "AV", "HU", "CP"];
    check("alpine_3", &[told(Cause::TooSlow, (5, 6), all, second)]);
    let second = "belt belt 2,16 2,11 7,11 7,12 10,12
                  put splitter 2,16 east left
                  put scanner 3,11 east
                  belt belt 4,14 7,14 7,15 10,15
                  put second_look 4,12 south";
    check("fogmoor_2", &[told(Cause::TooSlow, (4, 16), &["PT", "CP"], second)]);
    let second = "belt belt 2,6 2,2 7,2 7,5 8,5
                  put splitter 2,6 east left
                  put scanner 3,2 east";
    check("fogmoor_3", &[told(Cause::TooSlow, (3, 6), &["MO"], second)]);
}

#[test]
fn belts_that_are_too_slow_all_the_way_to_the_gate() {
    let from_hall = "belt fast_belt 0,31 30,31 30,28 2,28 2,25 31,25 31,3 28,3 28,0";
    check("costa_2", &[told(Cause::TooSlow, (0, 31), &["CR"], from_hall)]);
    let from_hall = "belt fast_belt 0,31 30,31 30,28 2,28 2,25 31,25 31,10 38,10 38,0";
    check(
        "costa_3",
        &[
            told(Cause::TooSlow, (0, 31), &["CR"], from_hall),
            told(Cause::TooSlow, (2, 27), &["PR"], from_hall),
        ],
    );
    let two_ways = "belt fast_belt 0,27 28,27 28,0";
    check("costa_5", &[told(Cause::TooSlow, (0, 27), &["KC"], two_ways)]);
}

/// Two towers that nobody reads for are no reason for a flight that is alone on its belt.
#[test]
fn towers_that_are_not_to_blame() {
    let faster = "belt fast_belt 0,31 5,31 5,30 7,30
                  belt fast_belt 18,31 30,31 30,28 31,28 31,10 38,10 38,0";
    let two_ways = "belt fast_belt 0,27 28,27 28,0";
    let start = world("costa_4");
    let faults = start.clone().faults();
    let is_blind = |fault: &sim::cause::Fault| fault.cause == Cause::NotRead;
    assert_eq!(faults.iter().filter(|fault| is_blind(fault)).count(), 2, "{faults:?}");
    check(
        "costa_4",
        &[
            told(Cause::TooSlow, (0, 27), &["PR", "KC"], two_ways),
            // Those that missed it for that reason stand before its gate for good.
            told(Cause::MissedBags, (28, 0), &["PR"], SEEN),
            told(Cause::TooSlow, (30, 31), &["CR"], faster),
        ],
    );
}

#[test]
fn a_tower_that_lets_go_too_late_and_one_whose_belt_is_too_slow() {
    let faster = "belt fast_belt 18,31 30,31 30,28 31,28 31,10 38,10 38,0";
    check(
        "costa_6",
        &[
            told(Cause::HeldTooLong, (14, 30), &["WD"], "lead 14,30 30"),
            told(Cause::HeldTooLong, (8, 30), &["WD"], SEEN),
            told(Cause::TooSlow, (10, 20), &["FF"], "belt fast_belt 0,20 28,20 28,0"),
            told(Cause::TooSlow, (28, 10), &["KC"], "belt fast_belt 0,27 28,27 28,0"),
            told(Cause::TooEarly, (28, 0), &["KC"], SEEN),
            told(Cause::LongWay, (0, 31), &["WD"], SEEN),
        ],
    );
    check(
        "costa_7",
        &[
            told(Cause::TooSlow, (30, 31), &["WD"], faster),
            told(Cause::LongWay, (0, 31), &["WD"], faster),
        ],
    );
}

#[test]
fn two_halls_on_one_belt() {
    let faster = "belt fast_belt 0,6 12,6
                  belt fast_belt 17,6 44,6";
    check("aurora_2", &[told(Cause::TooSlow, (4, 6), &["NP", "MS"], faster)]);
}

/// The page had said that a sign sent these bags to the wrong gate. They were late, rode past their
/// own exit, and the last plane on the belt took them.
#[test]
fn bags_that_were_late_before_they_ended_elsewhere() {
    let faster = "belt fast_belt 0,6 12,6
                  belt fast_belt 17,6 50,6 50,0";
    check("aurora_4", &[told(Cause::TooSlow, (4, 6), &["NP", "RE", "CO"], faster)]);
}

/// The airport as a code, opened by somebody else, has the evening it had here.
#[test]
fn a_visitor_sees_the_same_day() {
    for case in ["puddleton_11", "puddleton_17", "alpine_3", "costa_7", "fogmoor_3", "aurora_2"] {
        let mut here = night_before(case);
        let shared = Shared::decode(&here.share().encode()).expect("it was made here");
        let mut guest = World::visit(here.content.clone(), shared, 99).expect("it can stand");
        guest.apply(Command::OpenDay).expect("it is night");
        here.apply(Command::OpenDay).expect("it is night");
        let told = |mut world: World| {
            world.run_until(u32::MAX);
            let report = world.report().expect("the day is over");
            (report.delivered, report.losses.clone(), report.flights.clone())
        };
        assert_eq!(told(guest), told(here), "{case}");
    }
}
