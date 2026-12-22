//! The nights between the days: contracts, stamps, land, reports.

use sim::advice::{Advice, advice};
use sim::grid::{Cell, Dir};
use sim::part::PartKind;
use sim::snapshot::{self, FLOATS, Look, Snapshot, Window};
use sim::world::Time;
use sim::{Command, CommandError};

use crate::table::{Table, at, bare, content};

fn delivering() -> Table {
    let mut table = Table::new(bare());
    let ph = crate::table::to_flight(&table.world.content, "PH");
    table.belts(PartKind::Belt, &[(1, 5), (16, 5), (16, 1)]);
    table.belts(PartKind::Belt, &[(8, 4), (8, 1)]);
    table.place(vec![
        at(PartKind::Reader, 3, 5, Dir::East),
        at(PartKind::Diverter, 8, 5, Dir::East).mirrored(true).with_rule(ph),
    ]);
    table
}

#[test]
fn a_met_contract_pays_every_day_but_gives_its_stamp_once() {
    let mut table = delivering();
    let fee = table.world.content.airport.fee;
    let contract = table.world.content.airport.contracts[0].clone();
    let mut money = table.world.books.money;
    for day in 1..=2 {
        table.open();
        table.run_day();
        let earned = 50 * fee + contract.reward;
        assert_eq!(table.world.books.money, money + earned, "day {day}");
        money += earned;
        assert_eq!(table.world.books.stamps, contract.stamps);
    }
}

#[test]
fn offers_are_never_signed_twice_and_only_at_night() {
    let mut table = delivering();
    assert!(table.world.books.offers.is_empty(), "the first day has its own contract");
    table.open();
    table.run_day();
    let offer = table.world.books.offers[0].clone();
    assert!(!table.world.books.has_signed(&offer));
    table.world.apply(Command::SignContract { contract: offer.clone() }).unwrap();
    assert!(table.world.books.has_signed(&offer));
    let again = Command::SignContract { contract: offer };
    assert_eq!(table.world.apply(again), Err(CommandError::NotOffered));
    table.open();
    let by_day = Command::BuyParcel { parcel: 0 };
    assert!(table.world.apply(by_day).is_err());
}

/// Signs the first offer of the night and runs `days` days on which nothing arrives.
fn let_everybody_down(table: &mut Table, days: usize) {
    let offer = table.world.books.offers[0].clone();
    table.world.apply(Command::SignContract { contract: offer }).unwrap();
    for _ in 0..days {
        table.open();
        table.run_day();
    }
}

#[test]
fn an_airline_leaves_after_three_bad_days_and_may_come_back() {
    let mut table = delivering();
    table.open();
    table.run_day();
    let first = table.world.books.signed[0].contract.clone();
    let everything = table.world.layout.iter().map(|(_, part)| &part.spec);
    let remove = everything.filter(|spec| !spec.kind.is_fixed()).map(|spec| spec.cell).collect();
    table.world.apply(Command::Edit { remove, place: Vec::new() }).unwrap();
    let_everybody_down(&mut table, 2);
    assert_eq!(table.world.books.signed.len(), 2);
    let days_left = |table: &Table| -> Vec<u8> {
        table.world.report().unwrap().contracts.iter().map(|contract| contract.days_left).collect()
    };
    assert_eq!(days_left(&table), [1, 1]);
    table.open();
    table.run_day();
    assert_eq!(days_left(&table), [0, 0]);
    // One of them has to stay, or no plane would ever come again.
    assert_eq!(table.world.books.signed.len(), 1);
    assert!(table.world.books.stamped_before.contains(&first));
    assert!(table.world.books.offers.contains(&first), "it asks again");
    let stamps = table.world.books.stamps;
    table.world.apply(Command::SignContract { contract: first.clone() }).unwrap();
    assert!(table.world.books.signed.iter().any(|it| it.contract == first && it.stamped));
    assert_eq!(table.world.books.stamps, stamps, "its stamp was given long ago");
}

#[test]
fn an_unlock_costs_a_stamp_and_opens_its_parts() {
    let mut table = Table::new(content("puddleton"));
    let choices = table.world.books.choices(&table.world.content, table.world.seed);
    assert_eq!(choices.len(), 3);
    let unlock = Command::Unlock { group: choices[0] };
    assert_eq!(table.world.apply(unlock.clone()), Err(CommandError::NotOffered));
    table.world.books.stamps = 1;
    table.world.apply(unlock).unwrap();
    assert_eq!(table.world.books.stamps, 0);
    let group = &table.world.content.airport.unlocks[choices[0]];
    assert!(group.iter().all(|part| table.world.books.parts.contains(part)));
}

#[test]
fn land_must_be_bought_before_it_is_built_on() {
    let mut table = Table::new(content("puddleton"));
    let beyond = at(PartKind::Belt, 30, 5, Dir::East);
    let build = Command::Edit { remove: Vec::new(), place: vec![beyond] };
    assert_eq!(table.world.check(&build), Err(CommandError::NoGround));
    let money = table.world.books.money;
    table.world.apply(Command::BuyParcel { parcel: 1 }).unwrap();
    assert_eq!(table.world.books.money, money - table.world.content.airport.parcels[1].cost);
    table.world.books.money = 100;
    assert_eq!(table.world.check(&build), Ok(()));
}

#[test]
fn a_removed_part_gives_all_of_its_money_back() {
    let mut table = delivering();
    let money = table.world.books.money;
    table.place(vec![at(PartKind::Store, 30, 10, Dir::North)]);
    assert!(table.world.books.money < money);
    table.world.apply(Command::Edit { remove: vec![Cell::new(30, 8)], place: Vec::new() }).unwrap();
    assert_eq!(table.world.books.money, money);
}

#[test]
fn advice_names_what_cannot_work() {
    let mut table = Table::new(bare());
    table.belts(PartKind::Belt, &[(20, 10), (26, 10)]);
    table.place(vec![
        at(PartKind::Diverter, 22, 10, Dir::East),
        at(PartKind::SorterTrack, 30, 10, Dir::East),
    ]);
    let found = advice(&table.world);
    assert!(found.contains(&(Cell::new(22, 10), Advice::NoSideBelt)));
    assert!(found.contains(&(Cell::new(30, 10), Advice::OpenLoop)));
    table.belts(PartKind::Belt, &[(22, 11), (22, 12)]);
    let found = advice(&table.world);
    assert!(found.contains(&(Cell::new(22, 10), Advice::NoRule)), "{found:?}");
}

#[test]
fn heat_grows_where_bags_stand_and_starts_cold_every_day() {
    let mut table = Table::new(bare());
    table.belts(PartKind::Belt, &[(1, 5), (6, 5)]);
    table.open();
    table.run(20 * 40);
    let (hottest, seconds) = table.world.heat.hottest(&table.world.layout).unwrap();
    assert!(hottest.y == 5 && hottest.x <= 6 && seconds > 10, "{hottest:?} {seconds}");
    table.run_day();
    table.open();
    assert!(table.world.heat.hottest(&table.world.layout).is_none());
}

#[test]
fn a_snapshot_shows_every_bag_and_the_way_it_came() {
    let mut table = delivering();
    table.open();
    table.run(20 * 25);
    let mut snapshot = Snapshot::default();
    let look = Look { flights: vec![([1.0, 0.0, 0.0], 3); 32] };
    snapshot.build(&table.world, &look, Window::EVERYTHING);
    table.run(1);
    snapshot.build(&table.world, &look, Window::EVERYTHING);
    let below =
        table.world.bags.len() - table.world.queues.iter().map(|queue| queue.len()).sum::<usize>();
    let shown: usize = snapshot.bags.iter().map(|buffer| buffer.len() / FLOATS).sum();
    assert_eq!(shown, below);
    let bags = snapshot.bags.iter().flat_map(|buffer| buffer.as_chunks::<FLOATS>().0);
    let mut moved = 0;
    for bag in bags {
        let way_back = bag[16].hypot(bag[18]);
        assert!(way_back < 0.5, "a bag jumped {way_back} tiles");
        moved += usize::from(way_back > 0.01);
        let flags = bag[15] as u32;
        assert_eq!(flags & snapshot::FLAG_READ != 0, bag[12] == 1.0);
    }
    assert!(moved > 0);
}

#[test]
fn the_report_counts_what_happened() {
    let mut table = delivering();
    table.world.apply(Command::Edit { remove: vec![Cell::new(16, 3)], place: vec![] }).unwrap();
    table.open();
    table.run_day();
    assert_eq!(table.world.time, Time::Night);
    let report = table.world.report().unwrap();
    // GG backs up from the gap in its belt until PH cannot get to its diverter either.
    assert_eq!(report.planned, 50);
    assert!(report.delivered > 0 && report.delivered <= 26, "{}", report.delivered);
    assert_eq!(report.losses.values().sum::<u32>(), 50 - report.delivered);
    assert_eq!(report.on_time, report.delivered * 1000 / 50);
    let gg = table.world.content.flight_id("GG").unwrap();
    let line = report.flights.iter().find(|line| line.flight == gg).unwrap();
    assert_eq!((line.planned, line.loaded), (24, 0));
}

#[test]
fn a_snapshot_leaves_out_what_the_camera_does_not_see() {
    let mut table = delivering();
    table.open();
    table.run(20 * 25);
    let mut snapshot = Snapshot::default();
    let shown = |snapshot: &Snapshot| -> usize {
        snapshot.bags.iter().map(|buffer| buffer.len() / FLOATS).sum()
    };
    snapshot.build(&table.world, &Look::default(), Window::EVERYTHING);
    let all = shown(&snapshot);
    let window = Window { from: (4.0, 0.0), to: (9.0, 20.0) };
    snapshot.build(&table.world, &Look::default(), window);
    assert!(shown(&snapshot) > 0 && shown(&snapshot) < all);
    for bag in snapshot.bags.iter().flat_map(|buffer| buffer.as_chunks::<FLOATS>().0) {
        assert!(bag[3] > 3.0 && bag[3] < 10.0, "a bag at {}", bag[3]);
    }
    // A bag that comes back into view starts where it is instead of flying in.
    table.run(40);
    snapshot.build(&table.world, &Look::default(), Window::EVERYTHING);
    snapshot.build(&table.world, &Look::default(), window);
    table.run(40);
    snapshot.build(&table.world, &Look::default(), Window::EVERYTHING);
    for bag in snapshot.bags.iter().flat_map(|buffer| buffer.as_chunks::<FLOATS>().0) {
        let outside = bag[3] + bag[16] < 3.9 || bag[3] + bag[16] > 9.1;
        assert!(!outside || bag[16] == 0.0, "a bag flew in");
    }
}
