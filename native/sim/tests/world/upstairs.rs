//! What stands in front of the desks: it moves bags in time or to the next hall, and never changes how many.

use sim::content::Content;
use sim::units::{TICKS_PER_SECOND, seconds};
use sim::upstairs::{Offer, Piece, Stall};
use sim::world::World;
use sim::{Command, CommandError};

use crate::table::{Table, bare};

const COST: u32 = 400;

fn hall() -> Content {
    let mut content = bare();
    content.airport.upstairs =
        Piece::ALL.map(|piece| (piece, Offer { cost: COST, with: None })).into();
    content
}

fn stall(hall: u8, piece: Piece) -> Stall {
    Stall { hall, piece, flight: None }
}

fn sign(hall: u8, code: &str) -> Stall {
    Stall { flight: Some(code.into()), ..stall(hall, Piece::Signpost) }
}

fn put(table: &mut Table, stalls: Vec<Stall>) -> Result<(), CommandError> {
    table.world.apply(Command::Upstairs { stalls })
}

/// When bags come down in a hall, in order.
fn ticks(world: &World, hall: u8) -> Vec<u32> {
    let bags = world.flights.active().flat_map(|(_, flight)| &flight.arrivals);
    let mut ticks: Vec<u32> = bags.filter(|bag| bag.source == hall).map(|bag| bag.tick).collect();
    ticks.sort_unstable();
    ticks
}

#[test]
fn every_third_one_has_a_cup_of_tea() {
    let mut table = Table::new(hall());
    let before = ticks(&table.world, 0);
    put(&mut table, vec![stall(0, Piece::TeaStall)]).unwrap();
    let after = ticks(&table.world, 0);
    assert_eq!(before.len(), after.len());
    let sum = |all: &[u32]| all.iter().map(|tick| u64::from(*tick)).sum::<u64>();
    let late = (sum(&after) - sum(&before)) / u64::from(seconds(25));
    let third = before.len() as u64 / 3;
    assert!((third - 1..=third + 1).contains(&late), "{late} of {}", before.len());
}

#[test]
fn a_rope_lets_two_a_second_through() {
    let mut table = Table::new(hall());
    let before = ticks(&table.world, 0);
    put(&mut table, vec![stall(0, Piece::RopeQueue)]).unwrap();
    let after = ticks(&table.world, 0);
    assert_eq!(before.len(), after.len());
    assert!(after.windows(2).all(|pair| pair[1] - pair[0] >= TICKS_PER_SECOND / 2));
    assert!(before.iter().zip(&after).all(|(old, new)| old <= new), "nobody comes sooner");
}

#[test]
fn a_signpost_sends_one_flight_to_the_next_hall() {
    let mut table = Table::new(hall());
    let def = table.world.content.airport.flights[0].clone();
    let last = table.world.content.airport.sources.len() as u8 - 1;
    let next = if def.source == last { 0 } else { def.source + 1 };
    put(&mut table, vec![sign(def.source, &def.code)]).unwrap();
    let flight = table.world.flights.get(0);
    assert_eq!(flight.source, next);
    assert!(flight.arrivals.iter().all(|bag| bag.source == next));
    put(&mut table, Vec::new()).unwrap();
    assert_eq!(table.world.flights.get(0).source, def.source, "and they come back");
}

#[test]
fn it_is_sold_for_the_full_price_and_can_be_undone() {
    let mut table = Table::new(hall());
    let (money, before) = (table.world.books.money, ticks(&table.world, 0));
    put(&mut table, vec![stall(0, Piece::TeaStall), stall(0, Piece::RopeQueue)]).unwrap();
    assert_eq!(table.world.books.money, money - 2 * COST);
    table.world.apply(Command::Undo).unwrap();
    assert_eq!((table.world.books.money, ticks(&table.world, 0)), (money, before));
    table.world.apply(Command::Redo).unwrap();
    assert_eq!(table.world.books.upstairs.len(), 2);
    put(&mut table, Vec::new()).unwrap();
    assert_eq!(table.world.books.money, money);
}

#[test]
fn what_cannot_stand_there() {
    let mut table = Table::new(hall());
    let tea = || stall(0, Piece::TeaStall);
    assert_eq!(put(&mut table, vec![tea(), tea()]), Err(CommandError::OnlyOne));
    let code = table.world.content.airport.flights[0].code.clone();
    let here = table.world.content.airport.flights[0].source;
    let three =
        vec![stall(here, Piece::TeaStall), stall(here, Piece::RopeQueue), sign(here, &code)];
    assert_eq!(put(&mut table, three), Err(CommandError::NoGround));
    assert_eq!(put(&mut table, vec![stall(0, Piece::Signpost)]), Err(CommandError::WrongConfig));
    assert_eq!(put(&mut table, vec![stall(99, Piece::TeaStall)]), Err(CommandError::NothingThere));
    table.world.books.money = COST - 1;
    assert_eq!(put(&mut table, vec![tea()]), Err(CommandError::TooExpensive));
    table.open();
    assert_eq!(put(&mut table, vec![tea()]), Err(CommandError::NotNow));
    let mut early = hall();
    early
        .airport
        .upstairs
        .insert(Piece::TeaStall, Offer { cost: COST, with: Some("later".into()) });
    let mut table = Table::new(early);
    table.world.books.diary = Some(sim::evening::diary::Diary::default());
    assert_eq!(put(&mut table, vec![tea()]), Err(CommandError::Locked));
    assert_eq!(put(&mut Table::new(bare()), vec![tea()]), Err(CommandError::Locked));
}

#[test]
fn a_save_in_the_middle_of_the_day_knows_who_had_tea() {
    let mut table = Table::new(hall());
    put(&mut table, vec![stall(0, Piece::TeaStall), stall(0, Piece::RopeQueue)]).unwrap();
    table.open();
    table.run(seconds(20));
    let content = table.world.content.clone();
    let loaded = World::load(content, table.world.save().clone()).expect("it can be read");
    assert_eq!(ticks(&loaded, 0), ticks(&table.world, 0));
}

#[test]
fn whoever_says_goodbye_checks_in_when_the_door_opens() {
    let mut content = hall();
    (content.airport.flights[0].checkin, content.airport.flights[0].open) = ((5, 60), 60);
    let mut table = Table::new(content);
    let def = table.world.content.airport.flights[0].clone();
    let ticks = |table: &Table| -> Vec<u32> {
        table.world.flights.get(0).arrivals.iter().map(|bag| bag.tick).collect()
    };
    let before = ticks(&table);
    let goodbye = Stall { piece: Piece::Goodbye, ..sign(def.source, &def.code) };
    put(&mut table, vec![goodbye]).unwrap();
    let after = ticks(&table);
    assert_eq!(before.len(), after.len());
    assert!(after.iter().all(|tick| *tick >= seconds(60 - 8)), "nobody before the last hug");
    assert!(after.windows(2).all(|pair| pair[0] <= pair[1]), "in the order in which they came");
    assert!(after.iter().max() <= Some(&seconds(60 - 8 + 40 + 1)));
}
