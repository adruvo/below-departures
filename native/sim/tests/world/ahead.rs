//! Signs that look at the machine and not only at the bag: "when the way ahead is full".

use crate::table::{Table, at, bare, flight, to_flight};
use sim::arrival::{Novelty, Setting};
use sim::bag::BagKind;
use sim::event::{Loss, MotionKind};
use sim::grid::{Cell, Dir};
use sim::part::{Config, PartKind};
use sim::rule::Rule;
use sim::{Command, CommandError};
use std::collections::BTreeMap;

const BELT: PartKind = PartKind::Belt;

/// Both flights go to one gate each past a scanner on the main belt. A second scanner stands beside it,
/// and a diverter in front of the first one may use it.
fn two_scanners(rule: Option<Rule>) -> Table {
    let mut content = bare();
    content.airport.security = true;
    for code in ["PH", "GG"] {
        let flight = flight(&mut content, code);
        (flight.checkin, flight.bags) = ((1, 40), 70);
        flight.mix = BTreeMap::from([(BagKind::Cabin, 1)]);
        (flight.open, flight.close) = (5, 75);
    }
    let to_gate = to_flight(&content, "PH");
    let mut table = Table::new(content);
    table.belts(PartKind::FastBelt, &[(1, 5), (16, 5), (16, 1)]);
    table.belts(PartKind::FastBelt, &[(4, 6), (4, 8), (9, 8), (9, 6)]);
    table.belts(PartKind::FastBelt, &[(12, 4), (8, 4), (8, 1)]);
    table.place(vec![
        at(PartKind::Reader, 2, 5, Dir::East),
        at(PartKind::Scanner, 5, 5, Dir::East),
        at(PartKind::Scanner, 5, 8, Dir::East),
        at(PartKind::Diverter, 12, 5, Dir::East).mirrored(true).with_rule(to_gate),
    ]);
    if let Some(rule) = rule {
        table.place(vec![at(PartKind::Diverter, 4, 5, Dir::East).with_rule(rule)]);
    }
    table.open();
    table.run_day();
    table
}

fn late(table: &Table) -> usize {
    table.lost().iter().filter(|loss| matches!(loss, Loss::Late | Loss::LeftBehind)).count()
}

#[test]
fn what_does_not_fit_into_one_scanner_finds_the_other() {
    let everybody = Rule::default().when_full();
    let (alone, shared) = (two_scanners(None), two_scanners(Some(everybody)));
    assert!(late(&alone) > 20, "one scanner is too slow for this wave: {}", late(&alone));
    assert_eq!(late(&shared), 0);
}

#[test]
fn a_flight_can_be_named_that_gives_way() {
    let rule = to_flight(&bare(), "PH").when_full();
    let table = two_scanners(Some(rule));
    assert!(table.delivered("PH") > 0);
    assert!(late(&table) < late(&two_scanners(None)));
}

/// The side is a blind alley: once it is full as well, bags wait in front and go on straight.
#[test]
fn whoever_only_gives_way_goes_straight_on_when_that_moves_first() {
    let mut content = bare();
    let ph = flight(&mut content, "PH");
    (ph.checkin, ph.open, ph.close) = ((1, 20), 50, 100);
    let mut table = Table::new(content);
    table.belts(BELT, &[(1, 5), (8, 5), (8, 1)]);
    table.belts(BELT, &[(5, 6), (5, 7)]);
    let sign = at(PartKind::Diverter, 5, 5, Dir::East).with_rule(Rule::default().when_full());
    table.place(vec![at(PartKind::Reader, 2, 5, Dir::East), sign]);
    table.open();
    table.run(45 * 20);
    let aside = table.bags_at(5, 6).len() + table.bags_at(5, 7).len();
    assert!((1..5).contains(&aside), "{aside} bags left while the gate was shut");
    table.run_day();
    assert!(table.delivered("PH") + aside >= 26, "the others went on: {}", table.delivered("PH"));
}

#[test]
fn nothing_leaves_while_the_way_ahead_moves() {
    let mut table = Table::new(bare());
    table.belts(BELT, &[(1, 5), (16, 5), (16, 1)]);
    table.belts(BELT, &[(8, 4), (8, 1)]);
    let sign = at(PartKind::Diverter, 8, 5, Dir::East).mirrored(true);
    table.place(vec![
        at(PartKind::Reader, 3, 5, Dir::East),
        sign.with_rule(to_flight(&bare(), "PH").when_full()),
    ]);
    table.open();
    table.run_until(|world| world.bags.len() > 8);
    table.world.drain_motions();
    table.run(100);
    let pushed = |table: &mut Table| {
        table.world.drain_motions().iter().filter(|m| m.what == MotionKind::Pushed).count()
    };
    assert_eq!(pushed(&mut table), 0);
}

/// A loop without exits for anybody fills up. The sign that waits for that lets one bag in five off.
#[test]
fn a_full_loop_hands_out_what_it_cannot_carry() {
    let mut content = bare();
    for code in ["PH", "GG"] {
        flight(&mut content, code).checkin = (1, 30);
    }
    let mut table = Table::new(content);
    table.belts(BELT, &[(1, 5), (5, 5)]);
    let ring = sim::planner::ring(Cell::new(6, 4), Cell::new(9, 7), true);
    table.place(ring);
    table.belts(BELT, &[(10, 6), (20, 6)]);
    let exit = at(PartKind::SorterExit, 9, 6, Dir::South).mirrored(true);
    table.place(vec![
        at(PartKind::Reader, 3, 5, Dir::East),
        exit.with_rule(Rule::default().when_full()),
    ]);
    table.open();
    table.run(60 * 20);
    let trays = table.world.network.rings[0].trays.len();
    let load = table.world.network.rings[0].load();
    assert!(load + 3 >= trays, "it only skims: {load} of {trays}");
    let behind: usize = (10..=20).map(|x| table.bags_at(x, 6).len()).sum();
    assert!(behind > 5, "{behind} bags left the full loop");
}

#[test]
fn the_setting_comes_with_its_evening() {
    let mut content = bare();
    content.airport.arrives = BTreeMap::from([(Novelty::Setting(Setting::FullAhead), 2)]);
    let mut table = Table::new(content);
    table.belts(BELT, &[(1, 5), (8, 5), (8, 1)]);
    let config = Config::Rule(Rule::default().when_full());
    let mut sign = at(PartKind::Diverter, 5, 5, Dir::East);
    table.place(vec![sign.clone()]);
    let order = Command::Configure { cell: sign.cell, config: config.clone() };
    assert_eq!(table.world.check(&order), Err(CommandError::Locked));
    (sign.config, sign.cell) = (config, Cell::new(4, 5));
    let place = Command::Edit { remove: Vec::new(), place: vec![sign] };
    assert_eq!(table.world.check(&place), Err(CommandError::Locked));
    table.open();
    table.run_day();
    assert_eq!(table.world.check(&order), Ok(()));
    table.world.apply(order).unwrap();
    assert!(
        table
            .world
            .faults()
            .iter()
            .all(|fault| fault.cell != Cell::new(5, 5) || fault.cause != sim::cause::Cause::NoRule)
    );
}
