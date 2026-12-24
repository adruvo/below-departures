//! After the goal: the airport that never closes.

use std::sync::Arc;

use sim::books::endless::GOOD;
use sim::grid::Cell;
use sim::part::PartKind;
use sim::world::World;
use sim::{Command, CommandError};

use crate::table::{Table, bare};

fn planned(world: &World) -> usize {
    world.flights.active().map(|(_, flight)| flight.arrivals.len()).sum()
}

#[test]
fn a_finished_airport_grows_after_good_days_and_shrinks_after_bad_ones() {
    let mut content = bare();
    content.airport.goal = 1;
    content.airport.contracts[0].flights.truncate(1);
    let mut table = Table::new(content);
    assert_eq!(table.world.check(&Command::StayOpen), Err(CommandError::NotNow));
    table.belts(PartKind::Belt, &[(1, 5), (8, 5), (8, 1)]);
    table.world.books.finished = true;
    table.world.apply(Command::StayOpen).unwrap();
    assert_eq!(table.world.check(&Command::StayOpen), Err(CommandError::NothingThere));
    let first = planned(&table.world);

    table.open();
    table.run_day();
    let report = table.world.report().unwrap().clone();
    assert!(report.on_time >= GOOD, "{report:?}");
    assert_eq!(
        (table.world.books.endless.growth, table.world.books.endless.record),
        (5, report.delivered)
    );
    assert!(planned(&table.world) > first);
    assert!(report.medals != [0; 3]);

    // A save of such a night holds the same bags for tomorrow.
    let again = World::from_json(Arc::clone(&table.world.content), &table.world.to_json()).unwrap();
    assert_eq!(planned(&again), planned(&table.world));

    table.open();
    table.run_day();
    assert_eq!(table.world.report().unwrap().medals, [0; 3]);
    assert_eq!(table.world.books.endless.growth, 10);

    let record = table.world.books.endless.record;
    let remove = vec![Cell::new(8, 5)];
    table.world.apply(Command::Edit { remove, place: Vec::new() }).unwrap();
    table.open();
    table.run_day();
    assert_eq!((table.world.books.endless.growth, table.world.books.endless.record), (5, record));
}
