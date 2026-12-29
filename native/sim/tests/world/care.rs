//! Bags that need care: each kind has one rule, and breaking it shows at the place where it
//! happens.

use std::collections::BTreeMap;

use crate::table::{Table, at, bare, flight, to_flight};
use sim::bag::BagKind;
use sim::content::Content;
use sim::event::{Event, Loss};
use sim::grid::{Area, Cell, Dir};
use sim::node::PATIENCE_TICKS;
use sim::part::PartKind;
use sim::planner;
use sim::rule::Rule;

const BELT: PartKind = PartKind::Belt;

/// PH brings only bags of this kind, early enough for all of them. GG stays at home.
pub fn only(kind: BagKind, bags: u32) -> Content {
    let mut content = bare();
    let id = content.flight_id("PH").unwrap() as usize;
    content.airport.flights.truncate(id + 1);
    content.airport.contracts.retain(|contract| contract.flights.contains(&"PH".to_owned()));
    content.airport.contracts.truncate(1);
    content.airport.contracts[0].flights = vec!["PH".into()];
    content.airport.goal = 1;
    let only = flight(&mut content, "PH");
    only.mix = BTreeMap::from([(kind, 1)]);
    only.bags = bags;
    content
}

fn harmed(table: &Table) -> Vec<(Loss, Cell)> {
    table
        .events
        .iter()
        .filter_map(|event| match event {
            Event::Harmed { reason, cell, .. } => Some((*reason, *cell)),
            _ => None,
        })
        .collect()
}

#[test]
fn a_pram_does_not_fit_into_a_rack() {
    let mut table = Table::new(only(BagKind::Pram, 6));
    table.belts(BELT, &[(1, 5), (1, 9), (8, 9), (8, 7)]);
    table.place(vec![at(PartKind::Store, 8, 6, Dir::North)]);
    table.open();
    table.run_day();
    assert_eq!(table.delivered("PH"), 0);
    assert!(table.lost().iter().all(|loss| *loss == Loss::TooWide), "{:?}", table.lost());
}

#[test]
fn other_bags_wait_in_the_rack_for_their_plane() {
    let mut table = Table::new(only(BagKind::Trolley, 6));
    table.belts(BELT, &[(1, 5), (1, 9), (8, 9), (8, 7)]);
    table.place(vec![at(PartKind::Store, 8, 6, Dir::North), at(PartKind::Reader, 4, 9, Dir::East)]);
    table.place(vec![at(BELT, 8, 1, Dir::North)]);
    table.open();
    table.run_day();
    assert_eq!(table.lost(), []);
}

#[test]
fn racks_one_behind_the_other_are_one_long_rack() {
    let mut content = only(BagKind::Trolley, 9);
    let late = flight(&mut content, "PH");
    late.checkin = (1, 10);
    late.open = 60;
    late.close = 110;
    let mut table = Table::new(content);
    table.belts(BELT, &[(1, 5), (1, 14), (8, 14), (8, 12)]);
    table.place(vec![
        at(PartKind::Reader, 4, 14, Dir::East),
        at(PartKind::Store, 8, 11, Dir::North),
        at(PartKind::Store, 8, 6, Dir::North),
        at(BELT, 8, 1, Dir::North),
    ]);
    table.open();
    table.run(50 * 20);
    let line =
        table.world.network.line(table.world.layout.part_at(Cell::new(8, 6)).unwrap().lines[0]);
    assert!(line.items().len() >= 4, "the bags wait in the rack at the gate");
    table.run_day();
    assert_eq!(table.lost(), []);
}

/// A loop with one exit to the gate of PH.
fn loop_table(content: Content) -> Table {
    let mut table = Table::new(content);
    let rule = to_flight(&table.world.content, "PH");
    table.place(sim::planner::ring(Cell::new(6, 4), Cell::new(18, 8), true));
    table.belts(BELT, &[(1, 5), (5, 5)]);
    table.belts(BELT, &[(8, 3), (8, 1)]);
    table.place(vec![
        at(PartKind::Reader, 3, 5, Dir::East),
        at(PartKind::SorterExit, 8, 4, Dir::East).mirrored(true).with_rule(rule),
    ]);
    table
}

#[test]
fn an_instrument_breaks_when_it_is_tipped_off_a_tray() {
    let mut table = loop_table(only(BagKind::Instrument, 6));
    table.open();
    table.run_day();
    assert_eq!(table.lost(), [Loss::Broken; 6], "it reaches the plane in pieces");
    assert_eq!(harmed(&table), [(Loss::Broken, Cell::new(8, 4)); 6]);
}

#[test]
fn a_trolley_does_not_mind_the_drop() {
    let mut table = loop_table(only(BagKind::Trolley, 6));
    table.open();
    table.run_day();
    assert_eq!(table.lost(), []);
    assert_eq!(harmed(&table), []);
}

/// The way to PH with an arm at each of these columns.
fn arms(kind: BagKind, columns: &[i16]) -> Table {
    let mut table = Table::new(only(kind, 6));
    let mut corners = vec![(1, 5)];
    let mut row = 5;
    for column in columns {
        corners.push((*column, row));
        row += 2;
        corners.push((*column, row));
    }
    corners.extend([(12, row), (12, 3), (8, 3), (8, 1)]);
    table.belts(BELT, &corners);
    for (index, column) in columns.iter().enumerate() {
        let row = 5 + 2 * index as i16;
        // The belt leads on past the arm, so that it is an arm and no curve.
        table.belts(BELT, &[(*column, row), (*column + 1, row)]);
        table.place(vec![
            at(PartKind::Diverter, *column, row, Dir::East).with_rule(Rule::kind(kind)),
        ]);
    }
    table.open();
    table
}

#[test]
fn a_wet_box_takes_one_push_and_bursts_at_the_second() {
    let mut once = arms(BagKind::WetBox, &[3]);
    once.run_day();
    assert_eq!(once.lost(), []);
    let mut twice = arms(BagKind::WetBox, &[3, 6]);
    twice.run_day();
    assert_eq!(twice.lost(), [Loss::Burst; 6]);
    let mut dry = arms(BagKind::Box, &[3, 6]);
    dry.run_day();
    assert_eq!(dry.lost(), []);
}

/// Animals wait before a closed gate, in winter. `warm` lies under the belt where they stand.
fn winter(warm: Vec<Area>) -> Table {
    let mut content = only(BagKind::PetCrate, 3);
    content.airport.cold = true;
    content.airport.warm = warm;
    let flight = flight(&mut content, "PH");
    flight.checkin = (1, 5);
    flight.open = 60;
    flight.close = 90;
    let mut table = Table::new(content);
    table.belts(BELT, &[(1, 5), (8, 5), (8, 1)]);
    table.open();
    table
}

#[test]
fn an_animal_loses_patience_in_the_cold() {
    let mut table = winter(Vec::new());
    table.run_day();
    assert_eq!(table.lost(), [Loss::Upset; 3]);
    assert_eq!(harmed(&table).len(), 3, "each is told once");
}

#[test]
fn an_animal_waits_happily_on_a_warm_belt() {
    let mut table = winter(vec![Area { x: 8, y: 0, w: 1, h: 4 }]);
    table.run_day();
    assert_eq!(table.lost(), []);
    assert_eq!(table.delivered("PH"), 3);
}

#[test]
fn short_stops_add_up_until_the_patience_is_over() {
    let mut table = winter(Vec::new());
    table.run_until(|world| world.bags.ids().any(|id| world.bags.get(id).harm.is_some()));
    let cold = table.world.bags.ids().map(|id| table.world.bags.get(id).cold).max().unwrap();
    assert_eq!(cold, PATIENCE_TICKS);
}

/// A security lane for PH: scanner at (5, 5), its alarm exit to a second look below. The first of
/// the kinds may go around it.
pub fn security(kinds: &[BagKind], around: bool) -> Table {
    let mut content = only(kinds[0], 4);
    flight(&mut content, "PH").mix = kinds.iter().map(|kind| (*kind, 1)).collect();
    content.airport.security = true;
    let mut table = Table::new(content);
    table.belts(BELT, &[(1, 5), (10, 5), (10, 3), (8, 3), (8, 1)]);
    table.place(vec![at(PartKind::Scanner, 5, 5, Dir::East)]);
    table.belts(BELT, &[(6, 6), (6, 7)]);
    table.place(vec![at(PartKind::SecondLook, 6, 8, Dir::South)]);
    table.belts(BELT, &[(6, 10), (12, 10), (12, 3), (11, 3)]);
    if around {
        table.belts(BELT, &[(3, 4), (3, 3), (7, 3)]);
        table.place(vec![
            at(PartKind::Diverter, 3, 5, Dir::East).mirrored(true).with_rule(Rule::kind(kinds[0])),
        ]);
    }
    table.open();
    table
}

#[test]
fn a_scanner_is_found_again_with_its_second_look_and_the_way_back() {
    let table = security(&[BagKind::Cabin], false);
    let block = planner::screening(&table.world.layout);
    let has = |x, y| block.iter().any(|spec| spec.cells().any(|cell| cell == Cell::new(x, y)));
    assert!(has(5, 5) && has(6, 8) && has(12, 7), "{block:?}");
    assert!(!has(2, 5) && !has(8, 1), "the way before and after it stays: {block:?}");
    // Laid somewhere else it is one piece.
    let there = planner::moved(&block, Cell::new(5, 5), Cell::new(15, 12), 0);
    assert_eq!(there.len(), block.len());
    let bare = Table::new(bare());
    assert!(planner::screening(&bare.world.layout).is_empty());
}

#[test]
fn a_pouch_that_meets_a_scanner_is_opened_and_that_is_an_incident() {
    let mut table = security(&[BagKind::Pouch], false);
    table.run_day();
    assert_eq!(table.lost(), [Loss::Incident; 4]);
}

#[test]
fn a_pouch_needs_no_screening() {
    let mut table = security(&[BagKind::Pouch], true);
    table.run_day();
    assert_eq!(table.lost(), []);
    let mut trolleys = security(&[BagKind::Trolley], true);
    trolleys.run_day();
    assert_eq!(trolleys.lost(), [Loss::Unscreened; 4], "everybody else does");
}

#[test]
fn the_first_bag_of_a_kind_is_announced_once_a_day() {
    let mut table = Table::new(only(BagKind::Pram, 6));
    table.belts(BELT, &[(1, 5), (8, 5), (8, 1)]);
    table.open();
    table.run_day();
    let told: Vec<&Event> =
        table.events.iter().filter(|event| matches!(event, Event::SpecialBag { .. })).collect();
    assert_eq!(told, [&Event::SpecialBag { bag: BagKind::Pram, cell: Cell::new(0, 5) }]);
}
