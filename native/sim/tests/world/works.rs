//! Building works, gifts from the airport before, and hours that can be skipped.

use crate::table::{Table, at, bare, flight};
use sim::books::Gift;
use sim::books::works::{Gives, RIVAL_STAMPS, WorkDef};
use sim::content::{Content, Opening, Transfer};
use sim::grid::{Area, Cell, Dir};
use sim::part::{PartKind, PartSpec};
use sim::world::World;
use sim::{Command, CommandError};
use std::sync::Arc;

fn with(works: Vec<(&str, Gives)>) -> Content {
    let mut content = bare();
    content.airport.works = works
        .into_iter()
        .map(|(id, gives)| WorkDef {
            id: id.into(),
            cost: 1000,
            given: None,
            after: None,
            choice: None,
            gives,
        })
        .collect();
    content
}

fn build(table: &mut Table, work: &str) -> Result<(), CommandError> {
    table.world.apply(Command::Build { work: work.into() })
}

#[test]
fn a_work_is_paid_once_and_waits_for_the_one_before() {
    let mut content = with(vec![("dome", Gives::Look), ("lights", Gives::Look)]);
    content.airport.works[1].after = Some("dome".into());
    content.airport.money = 2500;
    let mut table = Table::new(content);
    assert_eq!(build(&mut table, "lights"), Err(CommandError::NotOffered));
    assert_eq!(build(&mut table, "dome"), Ok(()));
    assert_eq!(build(&mut table, "dome"), Err(CommandError::NothingThere));
    assert_eq!(build(&mut table, "lights"), Ok(()));
    assert_eq!(table.world.books.money, 500);
}

#[test]
fn colours_are_paid_once_and_changed_for_nothing() {
    let liveries = [("moss", 0), ("brass", 1)];
    let mut table =
        Table::new(with(liveries.map(|(id, livery)| (id, Gives::Livery { livery })).to_vec()));
    build(&mut table, "moss").unwrap();
    let money = table.world.books.money;
    let paint = |livery| Command::Paint { livery };
    assert_eq!(table.world.books.livery, 1);
    table.world.apply(paint(0)).unwrap();
    table.world.apply(paint(1)).unwrap();
    assert_eq!((table.world.books.livery, table.world.books.money), (1, money));
    assert_eq!(table.world.check(&paint(2)), Err(CommandError::NotOffered));
}

#[test]
fn a_stand_can_be_used_once_it_is_built() {
    let mut table = Table::new(with(vec![("pier", Gives::Stand { stand: 4 })]));
    let go = Command::MoveFlight { flight: 0, stand: 4 };
    assert_eq!(table.world.check(&go), Err(CommandError::NothingThere));
    build(&mut table, "pier").unwrap();
    assert_eq!(table.world.apply(go), Ok(()));
}

#[test]
fn a_wing_takes_half_of_the_bags_of_a_hall() {
    let mut table = Table::new(with(vec![("wing", Gives::Wing { source: 2, hall: 0 })]));
    build(&mut table, "wing").unwrap();
    table.open();
    table.run_until(|world| world.flights.get(1).next == 24);
    assert!(table.world.queues[2].len() >= 20);
}

#[test]
fn a_machine_there_is_only_one_of_can_be_bought() {
    let mut content = with(vec![("big_eye", Gives::Machine { part: PartKind::BigScanner })]);
    content.airport.parts.retain(|kind| *kind != PartKind::BigScanner);
    content.airport.most.insert(PartKind::BigScanner, 0);
    let mut table = Table::new(content);
    let eye = |x| Command::Edit {
        remove: Vec::new(),
        place: vec![at(PartKind::BigScanner, x, 8, Dir::East)],
    };
    assert_eq!(table.world.check(&eye(4)), Err(CommandError::Locked));
    build(&mut table, "big_eye").unwrap();
    assert_eq!(table.world.apply(eye(4)), Ok(()));
    assert_eq!(table.world.check(&eye(10)), Err(CommandError::OnlyOne));
}

#[test]
fn the_radar_and_the_crew_give_time() {
    let gives = [("radar", Gives::Radar { seconds: 5 }), ("crew", Gives::Crew { seconds: 6 })];
    let mut content = with(gives.to_vec());
    content.airport.sources.push(Opening {
        id: "wing".into(),
        cell: Cell::new(12, 0),
        dir: Dir::South,
        hatch: true,
        reclaim: false,
    });
    let source = content.airport.sources.len() as u8 - 1;
    let ph = flight(&mut content, "PH");
    ph.announce = Some(10);
    ph.transfers = vec![Transfer { source, at: 40, bags: 5 }];
    let mut table = Table::new(content);
    let hatch = |table: &Table| {
        let bags = table.world.flights.get(0).arrivals.iter();
        bags.filter(|bag| bag.source == source).map(|bag| bag.tick).min().unwrap()
    };
    let (gate, first) = (table.world.flights.get(0).announced, hatch(&table));
    build(&mut table, "radar").unwrap();
    build(&mut table, "crew").unwrap();
    assert_eq!(table.world.flights.get(0).announced, gate - 100);
    assert_eq!(hatch(&table), first - 120);
}

#[test]
fn gifts_come_before_the_first_morning() {
    let mut content = with(vec![("crane", Gives::Machine { part: PartKind::Tower })]);
    content.airport.head_start = Some("crane".into());
    content.airport.parcels[0].area = Area { x: 0, y: 0, w: 20, h: 13 };
    content.airport.parcels.push(sim::content::Parcel {
        id: "yard".into(),
        area: Area { x: 20, y: 0, w: 10, h: 13 },
        cost: 900,
    });
    content.airport.most.insert(PartKind::Tower, 0);
    let mut table = Table::new(content);
    let take = |gift| Command::Take { gift };
    table.world.apply(take(Gift::Land)).unwrap();
    assert!(table.world.layout.owns_parcel(1));
    assert_eq!(table.world.check(&take(Gift::Land)), Err(CommandError::NotOffered));
    let money = table.world.books.money;
    table.world.apply(take(Gift::Work)).unwrap();
    assert_eq!(table.world.most(PartKind::Tower), Some(1));
    assert_eq!(table.world.books.money, money);
    assert_eq!(table.world.check(&take(Gift::Stamp)), Err(CommandError::NotOffered));
    let replay = table.world.replay();
    let again = replay.run(std::sync::Arc::clone(&table.world.content)).unwrap();
    assert_eq!(again.to_json(), table.world.to_json());
    table.open();
    assert_eq!(table.world.check(&take(Gift::Stamp)), Err(CommandError::NotNow));
}

#[test]
fn only_a_finished_airport_pays_for_the_next_one() {
    let mut content = with(vec![]);
    content.airport.money = 5000;
    content.airport.goal = 1;
    content.airport.farewell = [(Gift::Stamp, 3000), (Gift::Land, 4000)].into();
    let mut table = Table::new(content);
    let pack = |gift| Command::Pack { gift };
    assert_eq!(table.world.check(&pack(Gift::Stamp)), Err(CommandError::NotNow));
    table.world.books.finished = true;
    assert_eq!(table.world.check(&pack(Gift::Work)), Err(CommandError::NothingThere));
    table.world.apply(pack(Gift::Stamp)).unwrap();
    assert_eq!(table.world.books.money, 2000);
    assert_eq!(table.world.books.packed, [Gift::Stamp]);
    assert_eq!(table.world.check(&pack(Gift::Stamp)), Err(CommandError::NotOffered));
    assert_eq!(table.world.check(&pack(Gift::Land)), Err(CommandError::TooExpensive));
}

#[test]
fn a_new_gate_brings_the_airline_that_waited_for_it() {
    let mut content = with(vec![("pier", Gives::Stand { stand: 5 })]);
    content.airport.stands.push(Opening {
        id: "new".into(),
        cell: Cell::new(3, 0),
        dir: Dir::North,
        hatch: false,
        reclaim: false,
    });
    let code = "AS".to_owned();
    flight(&mut content, &code).stand = 5;
    let mut great = content.airport.contracts[0].clone();
    (great.id, great.flights) = ("great".into(), vec![code.clone()]);
    great.needs = Some("pier".into());
    content.airport.contracts.retain(|contract| !contract.flights.contains(&code));
    content.airport.contracts.push(great);
    content.airport.goal = 1;
    assert_eq!(content.check(), Vec::<String>::new());
    let mut table = Table::new(content);
    let sign = Command::SignContract { contract: "great".into() };
    assert_eq!(table.world.check(&sign), Err(CommandError::NotOffered));
    build(&mut table, "pier").unwrap();
    table.world.apply(sign).unwrap();
    let id = table.world.content.flight_id(&code).unwrap();
    assert!(table.world.flights.get(id).active);
    assert!(!table.world.books.has_star(&table.world.content));
}

#[test]
fn no_piece_of_land_reaches_into_the_yard() {
    let mut content = with(Vec::new());
    content.airport.court = Some((0, 0, 2, 2).into());
    let problems = content.check();
    assert!(problems.contains(&"a piece of land reaches into the yard".into()), "{problems:?}");
}

#[test]
fn a_site_is_given_away_once() {
    let mut content =
        with(vec![("bridge", Gives::Look), ("park", Gives::Look), ("pond", Gives::Look)]);
    for work in &mut content.airport.works[..2] {
        work.choice = Some("site".into());
    }
    let mut table = Table::new(content);
    build(&mut table, "park").unwrap();
    assert_eq!(build(&mut table, "bridge"), Err(CommandError::Chosen));
    assert_eq!(table.world.chosen_instead("bridge").map(|work| work.id.as_str()), Some("park"));
    assert_eq!(table.world.chosen_instead("park").map(|work| work.id.as_str()), None);
    assert_eq!(build(&mut table, "pond"), Ok(()));
    // Stamps find another site.
    table.world.books.stamps = RIVAL_STAMPS;
    assert_eq!(build(&mut table, "bridge"), Ok(()));
    assert_eq!(table.world.books.stamps, 0);
}

#[test]
fn a_machine_that_was_built_as_a_work_stands_for_nothing() {
    let content = with(vec![("big_eye", Gives::Machine { part: PartKind::BigScanner })]);
    let mut table = Table::new(content);
    build(&mut table, "big_eye").unwrap();
    let money = table.world.books.money;
    let eye = PartSpec::new(PartKind::BigScanner, Cell::new(10, 5), Dir::East);
    assert_eq!(table.world.price_of(PartKind::BigScanner), 0);
    table.place(vec![eye.clone()]);
    assert_eq!(table.world.books.money, money);
    // Nobody gives money for it either.
    table.world.apply(Command::Edit { remove: vec![eye.cell], place: Vec::new() }).unwrap();
    assert_eq!(table.world.books.money, money);
}

#[test]
fn a_road_that_goes_below_the_floor_lets_belts_across() {
    let mut content = with(vec![("bridge", Gives::Bridge { tunnel: 0 })]);
    content.airport.tunnels = vec![Area { x: 10, y: 4, w: 2, h: 10 }];
    let mut table = Table::new(content);
    let across = PartSpec::new(PartKind::Belt, Cell::new(10, 8), Dir::East);
    let across = Command::Edit { remove: Vec::new(), place: vec![across] };
    assert_eq!(table.world.check(&across), Err(CommandError::Tunnel));
    build(&mut table, "bridge").unwrap();
    assert_eq!(table.world.apply(across.clone()), Ok(()));
    // Also after the game was closed.
    let content = Arc::clone(&table.world.content);
    let again = World::from_json(content, &table.world.to_json()).unwrap();
    assert_eq!(again.to_json(), table.world.to_json());
    assert!(!again.layout.is_tunnel(Cell::new(10, 8)));
}

#[test]
fn where_the_pipes_are_gone_a_tower_fits_in() {
    let mut content = with(vec![("house", Gives::Headroom { low: 0 })]);
    content.airport.low = vec![Area { x: 8, y: 4, w: 10, h: 10 }];
    content.airport.parts.push(PartKind::Tower);
    let mut table = Table::new(content);
    let tower = PartSpec::new(PartKind::Tower, Cell::new(10, 8), Dir::East);
    let tower = Command::Edit { remove: Vec::new(), place: vec![tower] };
    assert_eq!(table.world.check(&tower), Err(CommandError::TooLow));
    build(&mut table, "house").unwrap();
    assert_eq!(table.world.check(&tower), Ok(()));
    let again = Arc::clone(&table.world.content);
    let again = World::from_json(again, &table.world.to_json()).unwrap();
    assert_eq!(again.check(&tower), Ok(()));
}

#[test]
fn batteries_give_the_fuse_more_time() {
    let mut content = with(vec![("batteries", Gives::Batteries { seconds: 9 })]);
    content.airport.power = Some(100);
    let mut table = Table::new(content);
    let before = table.world.fuse_patience();
    build(&mut table, "batteries").unwrap();
    assert_eq!(table.world.fuse_patience(), before + 9);
}
