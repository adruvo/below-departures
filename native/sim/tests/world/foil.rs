//! The foil wrapper: what breaks or bursts gets through everything, for two seconds each.

use crate::care::only;
use crate::table::{Table, at, to_flight};
use sim::Command;
use sim::bag::{BagKind, Screening};
use sim::content::Content;
use sim::event::{Loss, MotionKind};
use sim::grid::{Cell, Dir};
use sim::node::WRAP_TICKS;
use sim::part::PartKind;
use sim::world::{Time, World};

const BELT: PartKind = PartKind::Belt;
const WRAPPER: Cell = Cell::new(5, 5);

/// A belt through a wrapper onto a loop, whose exit tips the bags towards their gate.
fn hall(content: Content, is_wrapped: bool) -> Table {
    let mut table = Table::new(content);
    let rule = to_flight(&table.world.content, "PH");
    table.place(sim::planner::ring(Cell::new(10, 4), Cell::new(18, 8), true));
    table.belts(BELT, &[(1, 5), (9, 5)]);
    table.belts(BELT, &[(12, 3), (8, 3), (8, 1)]);
    table.place(vec![
        at(PartKind::Reader, 3, 5, Dir::East),
        at(PartKind::SorterExit, 12, 4, Dir::East).mirrored(true).with_rule(rule),
    ]);
    if is_wrapped {
        table.place(vec![at(PartKind::FoilWrapper, WRAPPER.x, WRAPPER.y, Dir::East)]);
    }
    table
}

fn lost(kind: BagKind, is_wrapped: bool) -> Vec<Loss> {
    let mut table = hall(only(kind, 6), is_wrapped);
    table.open();
    table.run_day();
    table.lost()
}

#[test]
fn an_instrument_in_foil_survives_the_tray() {
    assert_eq!(lost(BagKind::Instrument, false), [Loss::Broken; 6]);
    assert_eq!(lost(BagKind::Instrument, true), []);
}

#[test]
fn a_wet_box_in_foil_may_be_pushed_again_and_again() {
    let pushes = |is_wrapped| {
        let mut table = Table::new(only(BagKind::WetBox, 6));
        let rule = to_flight(&table.world.content, "PH");
        let sign = |x, y, dir| at(PartKind::Diverter, x, y, dir).with_rule(rule.clone());
        table.belts(BELT, &[(1, 5), (10, 5)]);
        table.place(vec![at(PartKind::Reader, 2, 5, Dir::East), sign(9, 5, Dir::East)]);
        table.belts(BELT, &[(9, 6), (9, 9)]);
        table.place(vec![sign(9, 9, Dir::South)]);
        table.belts(BELT, &[(8, 9), (6, 9)]);
        table.place(vec![sign(6, 9, Dir::West)]);
        table.belts(BELT, &[(6, 8), (6, 7), (4, 7)]);
        if is_wrapped {
            table.place(vec![at(PartKind::FoilWrapper, WRAPPER.x, WRAPPER.y, Dir::East)]);
        }
        table.open();
        table.run_day();
        table.lost().iter().filter(|loss| **loss == Loss::Burst).count()
    };
    assert_eq!((pushes(false), pushes(true)), (6, 0));
}

#[test]
fn everybody_else_rides_through_without_a_stop() {
    let mut table = hall(only(BagKind::Trolley, 6), true);
    table.open();
    table.run_day();
    let motions = table.world.drain_motions();
    assert!(motions.iter().all(|motion| motion.what != MotionKind::Wrapping));
    assert_eq!(table.lost(), []);
}

#[test]
fn a_scanner_sees_nothing_but_foil() {
    let screened = |is_wrapped| {
        let mut content = only(BagKind::Instrument, 1);
        content.airport.security = true;
        let mut table = hall(content, is_wrapped);
        let scanner = at(PartKind::BigScanner, 14, 10, Dir::East);
        table.belts(BELT, &[(9, 5), (9, 10), (13, 10)]);
        table.place(vec![scanner]);
        table.open();
        let is_seen = |world: &World| {
            world.bags.ids().any(|id| world.bags.get(id).screening != Screening::Unscreened)
        };
        table.run_until(is_seen);
        let id = table.world.bags.ids().next().unwrap();
        (table.world.bags.get(id).screening, table.world.bags.get(id).flagged)
    };
    assert_eq!(screened(true).0, Screening::Suspicious);
    let (plain, is_flagged) = screened(false);
    assert_eq!(plain == Screening::Suspicious, is_flagged);
}

#[test]
fn foil_is_part_of_the_save() {
    let mut table = hall(only(BagKind::Instrument, 6), true);
    table.open();
    table.run_until(|world| world.bags.ids().any(|id| world.bags.get(id).wrapped));
    let text = table.world.to_json();
    let mut again = World::from_json(table.world.content.clone(), &text).unwrap();
    assert_eq!(again.to_json(), text);
    while again.time == Time::Day {
        again.step();
        table.world.step();
    }
    assert_eq!(again.report(), table.world.report());
}

#[test]
fn it_can_be_taken_away_in_the_middle_of_a_turn() {
    let mut table = hall(only(BagKind::Instrument, 6), true);
    table.open();
    table.run_until(|world| {
        world.layout.part_at(WRAPPER).is_some_and(|part| part.node.wait > WRAP_TICKS / 2)
    });
    table.world.apply(Command::Edit { remove: vec![WRAPPER], place: Vec::new() }).unwrap();
    table.run(20);
    table.world.apply(Command::Undo).unwrap();
    table.run_day();
}
