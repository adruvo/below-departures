//! Two belts that meet and do not do what the player meant: the advice has to know on which of them the
//! lost bags came.

use sim::cause::Cause;
use sim::grid::{Cell, Dir};
use sim::part::PartKind;
use sim::tip::Tip;

use crate::table::{Table, at, content, to_flight};

/// The hall as it stands on the first evening: the belt to gate 1 begins beside the long one.
#[test]
fn the_first_belt_of_the_game_wants_a_diverter_and_no_crossing() {
    let mut table = Table::new(content("puddleton"));
    let ph = table.world.content.flight_id("PH").unwrap();
    let of_ph = |flights: &[u8]| flights.contains(&ph);
    let fault = table.world.faults().into_iter().find(|fault| of_ph(&fault.flights)).unwrap();
    assert_eq!((fault.cause, fault.cell), (Cause::TurnedAway, Cell::new(8, 5)));
    table.open();
    table.run_day();
    let report = table.world.report().unwrap();
    let damage = report.damages.iter().find(|damage| of_ph(&damage.why.flights)).unwrap();
    assert_eq!((damage.why.cause, damage.why.place), (Cause::TurnedAway, Cell::new(8, 5)));
}

/// As in the first lesson: some bags are past the place when the diverter comes. Nothing is wrong any
/// more, so nobody is sent to look for a mistake.
#[test]
fn bags_that_came_before_the_repair_are_no_advice_for_tomorrow() {
    let mut table = Table::new(content("puddleton"));
    let ph = to_flight(&table.world.content, "PH");
    table.open();
    table.run(35 * 20);
    table.place(vec![at(PartKind::Diverter, 8, 5, Dir::East).mirrored(true).with_rule(ph)]);
    table.run_day();
    let report = table.world.report().unwrap();
    let causes: Vec<Cause> = report.damages.iter().map(|damage| damage.why.cause).collect();
    assert!(
        causes.iter().all(|cause| *cause == Cause::Mended) && !causes.is_empty(),
        "{:?}",
        report.damages
    );
    assert!(!matches!(report.tip, Some(Tip::Loss { .. })), "{:?}", report.tip);
}
