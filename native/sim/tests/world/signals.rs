//! What the picture is told about bags and belts in trouble.

use crate::care::only;
use crate::table::{Table, at, bare, flight};
use picture::geometry::Window;
use picture::snapshot::{FLAG_LATE, Look, Snapshot};
use sim::bag::BagKind;
use sim::cause::Cause;
use sim::grid::{Cell, Dir};
use sim::part::PartKind;

const BELT: PartKind = PartKind::Belt;

/// Bags below, and those of them that carry the mark of a missed plane.
fn marked(table: &Table) -> (usize, usize) {
    let mut snapshot = Snapshot::default();
    snapshot.build(&table.world, &Look::default(), Window::EVERYTHING);
    let rows = snapshot.bags.iter().flat_map(|batch| batch.rows()[..batch.count()].iter());
    let flags: Vec<u32> = rows.map(|row| row[15] as u32).collect();
    (flags.len(), flags.iter().filter(|flags| *flags & FLAG_LATE != 0).count())
}

#[test]
fn only_a_bag_that_cannot_reach_its_gate_any_more_is_marked() {
    let mut content = bare();
    // One bag of the other flight, whose gate is where the belt ends.
    flight(&mut content, "GG").bags = 1;
    let mut table = Table::new(content);
    // PH leaves at x 8, but this way leads far past it.
    table.belts(BELT, &[(1, 5), (16, 5)]);
    table.open();
    let close = table.world.flights.get(0).close;
    table.run(close - 20 * 20);
    let (below, late) = marked(&table);
    assert!(below > 5 && late == 0, "20 seconds are enough from everywhere: {below}, {late}");
    table.run(18 * 20);
    let (below, late) = marked(&table);
    assert!(late > 0 && late < below, "two seconds are enough for some: {below}, {late}");
    let doomed: u32 = table.world.doomed().iter().sum();
    assert!(doomed.abs_diff(late as u32) <= 1, "the board counts {doomed}, the view paints {late}");
    table.run(2 * 20);
    let (below, late) = marked(&table);
    assert!(late + 1 >= below, "the door is closed: {below}, {late}");
}

#[test]
fn a_jam_is_reported_where_it_begins() {
    let mut table = Table::new(bare());
    table.belts(BELT, &[(1, 5), (5, 5), (5, 9)]);
    table.belts(PartKind::FastBelt, &[(5, 10), (9, 10)]);
    table.open();
    table.run(20);
    assert_eq!(table.world.jams(), []);
    table.run(40 * 20);
    let jams = table.world.jams();
    assert_eq!(jams.len(), 1, "one queue, one jam: {jams:?}");
    assert_eq!(jams[0].cell, Cell::new(9, 10));
    assert!(jams[0].bags > 10);
    let holdups = table.world.holdups_now();
    assert_eq!(holdups.len(), 1, "one queue, one reason: {holdups:?}");
    assert_eq!(holdups[0].bags as usize, jams[0].bags);
    assert_eq!(holdups[0].why.cause, Cause::DeadEnd);
    // The queue finds a way out.
    table.place(vec![at(PartKind::LostFound, 10, 10, Dir::East)]);
    table.run(20 * 20);
    assert_eq!(table.world.jams(), []);
    assert_eq!(table.world.holdups_now(), []);
}

/// One flight alone in the hall. Its bags wait for the gate, and no faster belt would help them.
#[test]
fn bags_in_front_of_a_shut_gate_are_early_not_slow() {
    let mut content = only(BagKind::Trolley, 30);
    let early = flight(&mut content, "PH");
    (early.checkin, early.open, early.close) = ((1, 40), 90, 200);
    let mut table = Table::new(content);
    table.belts(BELT, &[(1, 5), (8, 5), (8, 1)]);
    table.place(vec![at(PartKind::Reader, 3, 5, Dir::East)]);
    table.open();
    let mut shown = 0;
    while table.world.flights.now < table.world.flights.get(0).open {
        for note in table.world.holdups_now() {
            assert_eq!((note.why.cause, note.why.place), (Cause::ShutGate, Cell::new(8, 0)));
            assert_eq!((note.why.flights, note.why.gate), (vec![0], Some(0)));
            shown += 1;
        }
        table.run(20);
    }
    assert!(shown > 20, "the bags stood there for a minute: {shown}");
}
