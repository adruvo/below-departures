//! The rebooking counter upstairs: a new tag for bags that missed their plane, for half the fee.

use crate::table::{Table, at, bare, flight};
use sim::Command;
use sim::books::works::{Gives, WorkDef};
use sim::cause::Cause;
use sim::content::Content;
use sim::event::{Loss, MotionKind};
use sim::grid::Dir;
use sim::part::PartKind;
use sim::wish::{Outcome, Wish};

const COUNTER: &str = "rebooking";
const LATE: u32 = 10;
const ON_TIME: u32 = 24;

/// All bags of PH come down after its door has closed. GG is the next plane of its airline.
fn day() -> Content {
    let mut content = bare();
    let airline = flight(&mut content, "PH").airline.clone();
    let ph = flight(&mut content, "PH");
    (ph.checkin, ph.open, ph.close, ph.bags) = ((8, 30), 1, 6, LATE);
    flight(&mut content, "GG").airline = airline;
    content.airport.works = vec![WorkDef {
        id: COUNTER.into(),
        cost: 100,
        given: None,
        after: None,
        choice: None,
        gives: Gives::Rebooking,
    }];
    content
}

/// One belt past a reader to the gate of GG, with the counter upstairs.
fn hall(content: Content) -> Table {
    let mut table = plain_hall(content);
    table.world.apply(Command::Build { work: COUNTER.into() }).unwrap();
    table
}

fn plain_hall(content: Content) -> Table {
    let mut table = Table::new(content);
    table.belts(PartKind::Belt, &[(1, 5), (16, 5), (16, 1)]);
    table.place(vec![at(PartKind::Reader, 2, 5, Dir::East)]);
    table
}

#[test]
fn late_bags_leave_with_the_next_plane_of_their_airline() {
    let mut table = hall(day());
    let (before, fee) = (table.world.books.money, table.world.content.airport.fee);
    table.open();
    table.run(sim::units::seconds(100));
    table.run_day();
    assert_eq!(table.delivered("GG"), ON_TIME as usize, "they are no bags of that flight");
    assert_eq!(table.lost(), [Loss::Rebooked; LATE as usize]);
    let report = table.world.report().unwrap();
    assert_eq!((report.delivered, report.fines), (ON_TIME, 0));
    assert_eq!(report.income, ON_TIME * fee + LATE * (fee / 2));
    let rewards = i64::from(report.rewards);
    assert_eq!(
        i64::from(table.world.books.money),
        i64::from(before) + i64::from(report.income) + rewards
    );
}

/// The contract of the flight they missed is as lost as without it, and its cause is still named.
#[test]
fn the_flight_they_missed_counts_them() {
    let mut table = hall(day());
    table.open();
    table.run_day();
    let report = table.world.report().unwrap();
    let ph = table.world.content.flight_id("PH").unwrap();
    let missed = report.flights.iter().find(|flight| flight.flight == ph).unwrap();
    assert_eq!((missed.planned, missed.loaded), (LATE, 0));
    assert_eq!(report.damages.iter().map(|damage| damage.bags).sum::<u32>(), LATE);
    assert!(report.damages.iter().all(|damage| damage.why.cause != Cause::Strayed));
}

#[test]
fn nobody_else_gets_a_new_tag() {
    let mut content = day();
    (flight(&mut content, "PH").open, flight(&mut content, "PH").close) = (20, 90);
    let mut table = hall(content);
    table.open();
    table.run_day();
    let motions = table.world.drain_motions();
    assert!(motions.iter().all(|motion| motion.what != MotionKind::Rebooked));
    assert_eq!(table.delivered("GG"), ON_TIME as usize);
}

/// Another airline takes no tag of this one: the bag rides on as it is.
#[test]
fn without_a_later_plane_it_does_nothing() {
    let mut content = day();
    flight(&mut content, "GG").airline = "grey_goose".to_owned();
    let mut table = hall(content);
    table.open();
    table.run_day();
    assert!(table.lost().iter().all(|loss| *loss != Loss::Rebooked));
    assert_eq!(table.lost().len(), LATE as usize);
}

#[test]
fn a_bag_that_misses_the_second_plane_too_is_simply_late() {
    let mut content = day();
    flight(&mut content, "GG").close = 34;
    let mut table = hall(content);
    table.open();
    table.run_day();
    assert!(table.lost().contains(&Loss::Late));
}

/// The new tag is part of the save.
#[test]
fn it_survives_a_save() {
    let mut table = hall(day());
    table.open();
    table.run_until(|world| world.bags.ids().any(|id| world.bags.get(id).missed.is_some()));
    let text = table.world.to_json();
    let mut again = sim::world::World::from_json(table.world.content.clone(), &text).unwrap();
    assert_eq!(again.to_json(), text);
    while again.time == sim::world::Time::Day {
        again.step();
        table.world.step();
    }
    assert_eq!(again.report(), table.world.report());
}

#[test]
fn without_the_counter_late_is_late() {
    let mut table = plain_hall(day());
    table.open();
    table.run_day();
    assert!(!table.lost().contains(&Loss::Rebooked));
    assert_eq!(table.lost().len(), LATE as usize);
}

/// The airline of the next plane asked for something. That is about its own bags, and those with a new tag
/// are not.
#[test]
fn a_new_tag_does_not_touch_the_wish_of_the_next_plane() {
    let mut content = day();
    let contracts = &mut content.airport.contracts;
    (contracts[0].flights, contracts[1].flights) = (vec!["PH".into()], vec!["GG".into()]);
    // Only bags somebody has a wish for are followed.
    contracts[0].wish = Some(Wish::Spread { percent: 100 });
    contracts[1].wish = Some(Wish::Spread { percent: 100 });
    let both = [contracts[0].id.clone(), contracts[1].id.clone()];
    content.airport.signed = both.into();
    let mut table = hall(content);
    // The last belt to a gate counts for nobody, so there has to be one more behind the desk.
    table.place(vec![at(PartKind::Reader, 12, 5, Dir::East)]);
    table.open();
    table.run_day();
    let report = table.world.report().unwrap();
    assert_eq!(report.losses.get(&Loss::Rebooked), Some(&LATE));
    let wish = report.contracts[1].wish.expect("it has one");
    assert_eq!((wish.outcome, wish.first), (Outcome::Kept, None));
}
