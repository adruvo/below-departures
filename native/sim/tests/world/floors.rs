//! Two floors: the way down, the way up, and what gets hurt on it.

use picture::batch::Batch;
use picture::geometry::Window;
use picture::snapshot::{Look, Snapshot};
use sim::CommandError;
use sim::bag::BagKind;
use sim::command::Command;
use sim::content::Content;
use sim::event::Loss;
use sim::grid::{Area, Cell, Dir, UPSTAIRS};
use sim::part::PartKind::{Belt, Lift, Reader, Spiral};
use sim::planner;

use crate::care::only;
use crate::table::{Table, at, bare};

/// The hall of PH opens upstairs, its gate is downstairs. PH brings `count` bags of one kind.
fn hall_upstairs(kind: BagKind, count: u32) -> Content {
    let mut content = only(kind, count);
    let airport = &mut content.airport;
    airport.floors = 2;
    let mut upper = airport.parcels[0].clone();
    upper.id = "upstairs".into();
    upper.area = Area { y: UPSTAIRS, ..upper.area };
    airport.parcels.push(upper);
    airport.sources[0].cell.y += UPSTAIRS;
    content
}

/// From the hall in row 5 upstairs over `way` at column 4 to the gate at column 8 below.
fn table_with(way: sim::part::PartKind, kind: BagKind) -> Table {
    let mut table = Table::new(hall_upstairs(kind, 12));
    let row = UPSTAIRS + 5;
    table.belts(Belt, &[(1, row), (3, row)]);
    table.place(vec![at(Reader, 2, row, Dir::East), at(way, 4, row, Dir::East)]);
    let (long, _) = way.size();
    table.belts(Belt, &[(4 + long, 5), (8, 5), (8, 1)]);
    table
}

#[test]
fn a_spiral_brings_bags_down() {
    let mut table = table_with(Spiral, BagKind::Trolley);
    table.open();
    table.run_day();
    assert_eq!(table.delivered("PH"), 12);
    assert_eq!(table.lost(), []);
}

#[test]
fn a_lift_works_in_both_directions() {
    let mut table = table_with(Lift, BagKind::Trolley);
    // Up again and down again before the gate.
    table.place(vec![at(Lift, 6, 5, Dir::East), at(Lift, 7, UPSTAIRS + 5, Dir::East)]);
    table.open();
    table.run_day();
    assert_eq!(table.delivered("PH"), 12);
}

#[test]
fn a_slide_breaks_instruments_and_a_lift_does_not() {
    let mut table = table_with(Spiral, BagKind::Instrument);
    table.open();
    table.run_day();
    assert_eq!(table.lost(), [Loss::Broken; 12]);
    let mut table = table_with(Lift, BagKind::Instrument);
    table.open();
    table.run_day();
    assert_eq!(table.delivered("PH"), 12);
}

#[test]
fn a_lift_is_slower_than_a_slide() {
    let ticks = |way| {
        let mut table = table_with(way, BagKind::Trolley);
        table.open();
        table.run_until(|world| world.flights.list.iter().any(|flight| flight.next == 12));
        table.run(20 * 10);
        table.world.bags.len()
    };
    assert!(ticks(Lift) >= ticks(Spiral));
}

#[test]
fn both_floors_have_to_be_free() {
    let mut table = table_with(Spiral, BagKind::Trolley);
    let edit = |place| Command::Edit { remove: Vec::new(), place };
    let below = edit(vec![at(Spiral, 12, 8, Dir::East)]);
    assert_eq!(table.world.check(&below), Err(CommandError::NoGround));
    // A belt under the slide replaces it on both floors.
    table.place(vec![at(Belt, 4, 5, Dir::East)]);
    assert!(table.world.layout.at(Cell::new(4, UPSTAIRS + 5)).is_none());
    let one_floor = Table::new(bare());
    let lift = edit(vec![at(Lift, 12, 8, Dir::East)]);
    assert_eq!(one_floor.world.check(&lift), Err(CommandError::NoGround));
}

#[test]
fn copies_keep_their_floors() {
    let row = UPSTAIRS + 5;
    let specs = [at(Belt, 5, 5, Dir::East), at(Spiral, 4, row, Dir::East)];
    let turned = planner::moved(&specs, Cell::new(4, 5), Cell::new(10, 10), 1);
    assert_eq!((turned[0].cell, turned[0].dir), (Cell::new(10, 11), Dir::South));
    assert_eq!(turned[1].cell, Cell::new(10, UPSTAIRS + 10));
    let lifted = planner::moved(&specs[..1], Cell::new(4, 5), Cell::new(10, UPSTAIRS + 10), 0);
    assert_eq!(lifted[0].cell, Cell::new(11, UPSTAIRS + 10));
}

#[test]
fn bags_glide_from_floor_to_floor() {
    for way in [Lift, Spiral] {
        let mut table = table_with(way, BagKind::Trolley);
        table.open();
        let mut snapshot = Snapshot::default();
        let mut heights = Vec::new();
        for _ in 0..20 * 60 {
            table.run(1);
            snapshot.build(&table.world, &Look::default(), Window::EVERYTHING);
            for bag in snapshot.bags.iter().flat_map(Batch::rows) {
                heights.push(bag[7]);
                assert!(bag[17].abs() < 0.4, "{way:?}: a bag jumps by {}", bag[17]);
            }
        }
        assert!(heights.iter().any(|height| *height > 2.5));
        assert!(heights.iter().any(|height| *height > 1.0 && *height < 1.6));
        assert!(heights.iter().any(|height| *height < 0.1));
    }
}
