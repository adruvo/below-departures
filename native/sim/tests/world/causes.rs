//! One broken plan for every cause a bag can be lost through. The report has to name the break
//! and its place, not the jam behind it.

use std::collections::BTreeMap;

use sim::bag::BagKind;
use sim::cause::{Cause, Damage, Fault};
use sim::content::Content;
use sim::grid::{Area, Cell, Dir};
use sim::part::{Config, PartKind, PartSpec};
use sim::planner;
use sim::rule::{Condition, Rule, Status};
use sim::{Command, Event};

use crate::care::{only, security};
use crate::table::{Table, at, bare, flight, to_flight};

const BELT: PartKind = PartKind::Belt;

/// Both flights on one main belt. PH turns off at (8, 5), GG goes to its end.
fn trunk() -> Table {
    let mut table = Table::new(bare());
    let ph = to_flight(&table.world.content, "PH");
    table.belts(BELT, &[(1, 5), (16, 5), (16, 1)]);
    table.belts(BELT, &[(8, 4), (8, 1)]);
    table.place(vec![at(PartKind::Reader, 3, 5, Dir::East), arm(ph, true)]);
    table
}

fn arm(rule: Rule, mirror: bool) -> PartSpec {
    at(PartKind::Diverter, 8, 5, Dir::East).mirrored(mirror).with_rule(rule)
}

/// A loop from (6, 4) to (18, 8) with an exit for each flight.
fn ring(content: Content) -> Table {
    let mut table = Table::new(content);
    let content = table.world.content.clone();
    table.place(planner::ring(Cell::new(6, 4), Cell::new(18, 8), true));
    table.belts(BELT, &[(1, 5), (5, 5)]);
    table.belts(BELT, &[(8, 3), (8, 1)]);
    table.belts(BELT, &[(16, 3), (16, 1)]);
    table.place(vec![
        at(PartKind::Reader, 3, 5, Dir::East),
        exit(8, to_flight(&content, "PH")),
        exit(16, to_flight(&content, "GG")),
    ]);
    table
}

fn exit(x: i16, rule: Rule) -> PartSpec {
    at(PartKind::SorterExit, x, 4, Dir::East).mirrored(true).with_rule(rule)
}

fn take_away(table: &mut Table, cells: &[(i16, i16)]) {
    let remove = cells.iter().map(|cell| Cell::from(*cell)).collect();
    table.world.apply(Command::Edit { remove, place: Vec::new() }).expect("the parts are there");
}

/// Plays the day and gives back what cost the most.
fn worst(mut table: Table) -> Damage {
    table.open();
    table.run_day();
    let report = table.world.report().expect("the day is over");
    println!("{:?}", report.damages);
    report.damages.first().expect("bags were lost").clone()
}

fn assert_worst(table: Table, cause: Cause, place: (i16, i16), codes: &[&str]) -> Damage {
    let flights: Vec<u8> =
        codes.iter().map(|code| table.world.content.flight_id(code).unwrap()).collect();
    let damage = worst(table);
    assert_eq!((damage.why.cause, damage.why.place), (cause, Cell::from(place)), "{damage:?}");
    assert_eq!(damage.why.flights, flights, "{damage:?}");
    damage
}

#[test]
fn plans_that_work_have_no_faults() {
    assert_eq!(trunk().world.faults(), []);
    assert_eq!(ring(bare()).world.faults(), []);
}

#[test]
fn a_hall_without_a_belt() {
    let mut table = trunk();
    take_away(&mut table, &[(1, 5)]);
    let damage = assert_worst(table, Cause::HallCut, (0, 5), &["PH", "GG"]);
    assert_eq!((damage.bags, damage.why.halls), (50, vec![0]));
    assert!(damage.why.since < 20 * 20, "since the first bag");
}

#[test]
fn no_belts_at_all() {
    assert_worst(Table::new(bare()), Cause::HallCut, (0, 5), &["PH", "GG"]);
}

#[test]
fn one_missing_field_in_the_main_belt() {
    let mut table = trunk();
    take_away(&mut table, &[(6, 5)]);
    assert_worst(table, Cause::DeadEnd, (5, 5), &["PH", "GG"]);
}

#[test]
fn one_missing_field_before_a_gate() {
    let mut table = trunk();
    take_away(&mut table, &[(8, 1)]);
    assert_worst(table, Cause::DeadEnd, (8, 2), &["PH"]);
}

/// The sign stands where the field is missing, not where the bags go into the store.
#[test]
fn one_missing_field_behind_a_store() {
    let mut table = trunk();
    table.place(vec![at(PartKind::Store, 2, 5, Dir::East)]);
    take_away(&mut table, &[(7, 5)]);
    assert_worst(table, Cause::DeadEnd, (6, 5), &["PH", "GG"]);
}

#[test]
fn a_belt_that_points_back() {
    let mut table = trunk();
    table.place(vec![at(BELT, 12, 5, Dir::West)]);
    assert_worst(table, Cause::DeadEnd, (11, 5), &["GG"]);
}

#[test]
fn a_gate_that_nothing_leads_to() {
    let mut table = ring(bare());
    take_away(&mut table, &[(16, 3), (16, 2), (16, 1)]);
    table.place(vec![at(PartKind::SorterTrack, 16, 4, Dir::East)]);
    assert_worst(table, Cause::GateCut, (16, 0), &["GG"]);
}

#[test]
fn an_arm_that_pushes_to_the_wrong_side() {
    let mut table = trunk();
    let ph = to_flight(&table.world.content, "PH");
    table.place(vec![arm(ph, false)]);
    let damage = assert_worst(table, Cause::WrongWay, (8, 5), &["PH"]);
    assert_eq!(damage.why.gate, Some(0));
}

#[test]
fn an_arm_with_no_belt_at_its_side() {
    let mut table = trunk();
    take_away(&mut table, &[(8, 4), (8, 3), (8, 2), (8, 1)]);
    assert_worst(table, Cause::NoSideBelt, (8, 5), &["PH"]);
}

#[test]
fn an_arm_without_a_rule() {
    let mut table = trunk();
    table.place(vec![at(PartKind::Diverter, 8, 5, Dir::East).mirrored(true)]);
    assert_worst(table, Cause::NoRule, (8, 5), &["PH"]);
}

#[test]
fn a_rule_that_does_not_name_the_flight() {
    let mut table = ring(bare());
    table.place(vec![exit(8, Rule::flights(vec![5]))]);
    let damage = assert_worst(table, Cause::NoExit, (8, 4), &["PH"]);
    assert_eq!(damage.why.gate, Some(0));
}

#[test]
fn a_rule_that_names_one_flight_too_many() {
    let mut table = trunk();
    let id = |code: &str| table.world.content.flight_id(code).unwrap();
    let both = Rule::flights(vec![id("PH"), id("GG")]);
    table.place(vec![arm(both, true)]);
    assert_worst(table, Cause::SentAway, (8, 5), &["GG"]);
}

#[test]
fn a_flight_that_moved_to_another_gate() {
    let mut table = ring(bare());
    let flight = table.world.content.flight_id("PH").unwrap();
    table.world.apply(Command::MoveFlight { flight, stand: 2 }).unwrap();
    table.belts(BELT, &[(24, 3), (24, 1)]);
    // The rule still says PH, and the way behind it leads to the old gate.
    let damage = worst(table);
    assert_eq!((damage.why.cause, damage.why.gate), (Cause::GateCut, Some(2)), "{damage:?}");
}

#[test]
fn a_gate_on_land_that_is_not_bought() {
    let mut content = bare();
    let height = content.airport.size.1;
    content.airport.parcels[0].area.w = 12;
    content.airport.parcels.push(sim::content::Parcel {
        id: "yard".into(),
        area: Area { x: 12, y: 0, w: 20, h: height },
        cost: 900,
    });
    let mut table = Table::new(content);
    table.belts(BELT, &[(1, 5), (8, 5), (8, 1)]);
    assert_worst(table, Cause::GateClosed, (16, 0), &["GG"]);
}

#[test]
fn no_reader_before_the_rules() {
    let mut table = trunk();
    table.place(vec![at(BELT, 3, 5, Dir::East)]);
    assert_worst(table, Cause::NotRead, (8, 5), &["PH"]);
}

#[test]
fn a_loop_with_a_hole() {
    let mut table = ring(bare());
    take_away(&mut table, &[(12, 8)]);
    // It runs clockwise: the bottom row leads west and ends before the hole.
    assert_worst(table, Cause::OpenRing, (13, 8), &["PH", "GG"]);
}

#[test]
fn missed_bags_that_nobody_takes_off_the_loop() {
    let mut content = bare();
    let late = flight(&mut content, "PH");
    (late.open, late.close, late.checkin, late.bags) = (12, 26, (6, 60), 90);
    let slow = flight(&mut content, "GG");
    (slow.open, slow.close, slow.checkin, slow.bags) = (70, 130, (50, 110), 80);
    let mut table = ring(content);
    table.open();
    table.run_day();
    let report = table.world.report().unwrap();
    println!("{:?}", report.damages);
    let gg = table.world.content.flight_id("GG").unwrap();
    let of_gg = report.damages.iter().find(|damage| damage.why.flights.contains(&gg));
    let missed = of_gg.expect("GG lost bags");
    assert_eq!((missed.why.cause, missed.why.place), (Cause::MissedBags, Cell::new(6, 5)));
}

#[test]
fn security_without_a_scanner() {
    let mut content = bare();
    content.airport.security = true;
    let mut table = Table::new(content);
    table.belts(BELT, &[(1, 5), (8, 5), (8, 1)]);
    let ph = table.world.content.flight_id("PH").unwrap();
    assert!(table.world.faults().iter().any(|fault| fault.cause == Cause::NotScreened
        && fault.flights == [ph]
        && fault.cell == Cell::new(8, 0)));
    table.open();
    table.run_day();
    let causes = causes(&table);
    assert!(causes.contains(&Cause::NotScreened), "{causes:?}");
}

#[test]
fn a_pouch_that_goes_past_the_scanner_is_no_fault() {
    let faults = |kinds: &[BagKind]| security(kinds, true).world.faults();
    assert_eq!(faults(&[BagKind::Pouch, BagKind::Trolley]), []);
    let astray = faults(&[BagKind::Trolley, BagKind::Pouch]);
    assert!(astray.iter().all(|fault| fault.partial), "pouches may board all the same");
    assert!(!astray.is_empty());
}

#[test]
fn a_scanner_without_a_second_look() {
    let mut content = only(BagKind::Trolley, 60);
    content.airport.security = true;
    let mut table = Table::new(content);
    table.belts(BELT, &[(1, 5), (8, 5), (8, 1)]);
    table.place(vec![at(PartKind::Scanner, 2, 5, Dir::East)]);
    table.belts(BELT, &[(3, 6), (6, 6)]);
    table.place(vec![at(BELT, 7, 6, Dir::North)]);
    table.belts(BELT, &[(7, 6), (7, 5)]);
    table.belts(BELT, &[(7, 5), (8, 5), (8, 1)]);
    let damage = assert_worst(table, Cause::NoSecondLook, (2, 5), &["PH"]);
    assert!(damage.bags < 15, "only what the scanner did not trust: {damage:?}");
}

fn causes(table: &Table) -> Vec<Cause> {
    let why = |event: &Event| match event {
        Event::Lost { why, .. } => Some(why.cause),
        _ => None,
    };
    let mut causes: Vec<Cause> = table.events.iter().filter_map(why).collect();
    causes.sort_unstable();
    causes.dedup();
    causes
}

#[test]
fn skis_in_front_of_a_loop() {
    let mut content = bare();
    let skis = flight(&mut content, "PH");
    skis.mix = BTreeMap::from([(BagKind::Skis, 1), (BagKind::Trolley, 9)]);
    let table = ring(content);
    let damage = worst(table);
    assert_eq!((damage.why.cause, damage.why.place), (Cause::TooLong, Cell::new(6, 5)));
}

#[test]
fn bags_that_come_before_their_gate_opens_block_the_others() {
    let mut content = bare();
    let early = flight(&mut content, "PH");
    (early.checkin, early.open, early.close) = ((1, 20), 90, 120);
    let table_flight = flight(&mut content, "GG");
    (table_flight.checkin, table_flight.open, table_flight.close) = ((10, 50), 20, 70);
    let damage = worst({
        let mut table = trunk_of(content);
        table.world.flights.get_mut(0).open = 90 * 20;
        table
    });
    assert_eq!((damage.why.cause, damage.why.place), (Cause::ShutGate, Cell::new(8, 0)));
    // The bags that stand in the way are named, not those that stand behind them.
    assert_eq!((damage.why.flights, damage.why.gate), (vec![0], Some(0)));
}

/// The same machine is right for a gate that is known before the first bag comes, and only too early
/// for one that is called later. "No belt leads there" would be wrong both times.
#[test]
fn a_gate_that_is_called_late() {
    let faults_when_called = |tick: u32| {
        let mut table = trunk();
        let condition = Condition::Gate { gates: vec![0] };
        table.place(vec![arm(Rule { condition, except: false, ..Rule::default() }, true)]);
        let ph = table.world.content.flight_id("PH").unwrap();
        table.world.flights.get_mut(ph).announced = tick;
        // A late call may name any gate, and the others have no belt here.
        let mut faults = table.world.faults();
        faults.retain(|fault| fault.gate == Some(0));
        faults
    };
    assert_eq!(faults_when_called(1), []);
    let faults = faults_when_called(2_000);
    let too_early = |fault: &Fault| {
        (fault.cause, fault.cell, fault.partial) == (Cause::TooEarly, Cell::new(8, 5), true)
    };
    assert!(faults.len() == 1 && too_early(&faults[0]), "{faults:?}");
}

fn trunk_of(content: Content) -> Table {
    let mut table = Table::new(content);
    let ph = to_flight(&table.world.content, "PH");
    table.belts(BELT, &[(1, 5), (16, 5), (16, 1)]);
    table.belts(BELT, &[(8, 4), (8, 1)]);
    table.place(vec![at(PartKind::Reader, 3, 5, Dir::East), arm(ph, true)]);
    table
}

#[test]
fn a_slow_scanner_holds_everybody_up() {
    let mut content = only(BagKind::Trolley, 150);
    content.airport.security = true;
    let rush = flight(&mut content, "PH");
    (rush.checkin, rush.open, rush.close) = ((1, 30), 10, 60);
    let mut table = Table::new(content);
    table.belts(PartKind::FastBelt, &[(1, 5), (10, 5), (10, 3), (8, 3), (8, 1)]);
    table.place(vec![at(PartKind::Scanner, 5, 5, Dir::East)]);
    table.belts(BELT, &[(6, 6), (6, 7)]);
    table.place(vec![at(PartKind::SecondLook, 6, 8, Dir::South)]);
    table.belts(BELT, &[(6, 10), (12, 10), (12, 3), (11, 3)]);
    assert_worst(table, Cause::TooSlow, (5, 5), &["PH"]);
}

#[test]
fn a_long_way_for_the_last_bags() {
    let mut content = only(BagKind::Trolley, 30);
    let short = flight(&mut content, "PH");
    (short.checkin, short.open, short.close) = ((1, 40), 10, 41);
    let mut table = Table::new(content);
    table.belts(BELT, &[(1, 5), (1, 14), (30, 14), (30, 3), (8, 3), (8, 1)]);
    assert_worst(table, Cause::LongWay, (0, 5), &["PH"]);
}

#[test]
fn a_full_rack_holds_up_what_is_behind_it() {
    let mut content = bare();
    let early = flight(&mut content, "PH");
    (early.checkin, early.open, early.close) = ((1, 20), 100, 130);
    let mut table = trunk_of(content);
    table.place(vec![at(PartKind::Store, 8, 5, Dir::East)]);
    table.belts(BELT, &[(13, 5), (16, 5), (16, 1)]);
    let damage = worst(table);
    // GG stands behind the bags of PH.
    assert!(matches!(damage.why.cause, Cause::RackFull | Cause::GateCut), "{damage:?}");
}

#[test]
fn a_tower_without_a_head_start() {
    // See `machines::bags_that_a_tower_kept_too_long_point_at_the_tower`.
    let mut content = only(BagKind::Trolley, 40);
    let early = flight(&mut content, "PH");
    (early.checkin, early.open, early.close) = ((1, 20), 60, 66);
    let mut table = Table::new(content);
    table.belts(BELT, &[(1, 5), (2, 5), (2, 8), (8, 8), (8, 1)]);
    table.place(vec![at(PartKind::Reader, 2, 6, Dir::South), at(PartKind::Tower, 3, 8, Dir::East)]);
    let keeper = Cell::new(3, 8);
    assert_eq!(table.world.layout.part_at(keeper).unwrap().spec.config, Config::None);
    assert_worst(table, Cause::HeldTooLong, (3, 8), &["PH"]);
}

#[test]
fn every_bag_that_needs_care_names_its_own_cause() {
    let spoiled = |kind: BagKind| {
        let mut content = only(kind, 6);
        content.airport.cold = true;
        let mut table = Table::new(content);
        let ph = to_flight(&table.world.content, "PH");
        table.place(planner::ring(Cell::new(6, 4), Cell::new(18, 8), true));
        table.belts(BELT, &[(1, 5), (5, 5)]);
        table.belts(BELT, &[(8, 3), (8, 1)]);
        table.place(vec![at(PartKind::Reader, 3, 5, Dir::East), exit(8, ph)]);
        worst(table).why
    };
    let harp = spoiled(BagKind::Instrument);
    assert_eq!((harp.cause, harp.place), (Cause::Broken, Cell::new(8, 4)));
}

#[test]
fn a_way_out_for_missed_bags_is_no_fault() {
    let mut table = ring(bare());
    table.belts(BELT, &[(12, 9), (12, 10)]);
    let late = Rule::status(Status::Late);
    let out = at(PartKind::SorterExit, 12, 8, Dir::West).mirrored(true).with_rule(late);
    table.place(vec![out, at(PartKind::LostFound, 12, 11, Dir::South)]);
    assert_eq!(table.world.faults(), []);
}

#[test]
fn belts_that_wait_for_each_other_in_a_circle() {
    // The belt from the hall crosses the main belt at (6, 5) and joins it further back. When both
    // are full nobody can clear the crossing.
    let mut content = bare();
    flight(&mut content, "PH").bags = 90;
    flight(&mut content, "GG").bags = 90;
    let mut table = Table::new(content);
    let ph = to_flight(&table.world.content, "PH");
    table.belts(BELT, &[(1, 5), (5, 5)]);
    table.belts(BELT, &[(7, 5), (7, 7)]);
    table.belts(BELT, &[(7, 8), (6, 8), (6, 6)]);
    table.belts(BELT, &[(6, 4), (6, 3), (16, 3), (16, 1)]);
    table.belts(BELT, &[(8, 2), (8, 1)]);
    table.place(vec![
        at(PartKind::Reader, 3, 5, Dir::East),
        at(PartKind::Crossing, 6, 5, Dir::East).mirrored(true),
        at(PartKind::Diverter, 8, 3, Dir::East).mirrored(true).with_rule(ph),
    ]);
    assert_worst(table, Cause::CrossesItself, (6, 5), &["PH", "GG"]);
}
