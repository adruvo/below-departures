//! The machines that hold bags on no belt, the ground they need, and flights that nobody knows
//! the gate of yet.

use crate::table::{Table, at, bare, belts, flight, to_flight};
use picture::geometry::Window;
use picture::snapshot::{Look, Snapshot};
use sim::cause::Cause;
use sim::content::{Content, Opening, Transfer};
use sim::event::Event;
use sim::grid::{Area, Cell, Dir};
use sim::part::{Config, PartKind, PartSpec};
use sim::planner;
use sim::rule::Rule;
use sim::tip::Tip;
use sim::units::TICKS_PER_SECOND;
use sim::world::World;
use sim::{Command, CommandError};
use std::sync::Arc;

const BELT: PartKind = PartKind::Belt;

fn edit(place: Vec<PartSpec>) -> Command {
    Command::Edit { remove: Vec::new(), place }
}

/// PH with an early check-in and a late gate; everything rides through one tower on row 8 to a
/// diverter below stand 0. GG goes straight on to stand 1.
fn tower_table(mut content: Content, lead: Option<u32>) -> Table {
    let early = flight(&mut content, "PH");
    early.checkin = (1, 20);
    early.open = 60;
    early.close = 100;
    early.bags = 40;
    let rule = to_flight(&content, "PH");
    let mut table = Table::new(content);
    table.belts(BELT, &[(1, 5), (2, 5), (2, 8), (16, 8), (16, 1)]);
    table.belts(BELT, &[(8, 7), (8, 1)]);
    let mut tower = at(PartKind::Tower, 3, 8, Dir::East);
    if let Some(seconds) = lead {
        tower.config = Config::Lead(seconds);
    }
    table.place(vec![
        at(PartKind::Reader, 2, 6, Dir::South),
        tower,
        at(PartKind::Diverter, 8, 8, Dir::East).mirrored(true).with_rule(rule),
    ]);
    table.open();
    table
}

fn stock(table: &Table, x: i16, y: i16) -> usize {
    table.world.layout.part_at(Cell::new(x, y)).unwrap().node.stock.len()
}

#[test]
fn a_tower_keeps_early_bags_and_lets_the_others_through() {
    let mut table = tower_table(bare(), None);
    table.run(58 * 20);
    assert_eq!((stock(&table, 3, 8), table.delivered("PH")), (40, 0));
    assert!(table.delivered("GG") > 10, "a gate that is open does not wait");
    table.run_day();
    assert_eq!((table.delivered("PH"), table.delivered("GG"), table.lost()), (40, 24, vec![]));
}

#[test]
fn a_tower_with_a_head_start_has_bags_at_the_gate_when_it_opens() {
    let first = |lead| {
        let mut table = tower_table(bare(), lead);
        table.run_until(|world| world.flights.get(0).loaded > 0);
        table.world.flights.now
    };
    assert!(first(Some(10)) + 60 < first(None));
}

/// The gate is open for too short a time to empty the tower through it.
#[test]
fn bags_that_a_tower_kept_too_long_point_at_the_tower() {
    let tip = |lead| {
        let mut content = bare();
        for contract in &mut content.airport.contracts {
            contract.flights.retain(|code| code == "PH");
        }
        let mut table = tower_table(content, lead);
        table.world.flights.get_mut(0).close = 66 * TICKS_PER_SECOND;
        table.run_day();
        table.world.report().and_then(|report| report.tip.clone())
    };
    let Some(Tip::Loss { damage, .. }) = tip(None) else { panic!("{:?}", tip(None)) };
    assert_eq!((damage.why.cause, damage.why.place), (Cause::HeldTooLong, Cell::new(3, 8)));
    assert!(damage.bags > 10, "{damage:?}");
    // Whoever does what the page says loses fewer bags every time, until it says something else.
    let (mut before, mut why) = (damage.bags, damage.why);
    while why.cause == Cause::HeldTooLong {
        let seconds = why.seconds.expect("it says how many seconds");
        let Some(Tip::Loss { damage, .. }) = tip(Some(seconds)) else { return };
        assert!(damage.bags < before, "{before} before, then {damage:?}");
        (before, why) = (damage.bags, damage.why);
    }
}

#[test]
fn a_tower_that_is_torn_down_gives_its_bags_back() {
    let mut table = tower_table(bare(), None);
    table.run(40 * 20);
    let inside = stock(&table, 3, 8);
    assert!(inside > 20);
    let remove = vec![Cell::new(4, 10)];
    table.world.apply(Command::Edit { remove, place: Vec::new() }).unwrap();
    assert!(table.world.queues[0].len() >= inside);
    table.world.audit().unwrap();
}

#[test]
fn machines_with_bags_inside_survive_a_save() {
    let mut table = tower_table(bare(), None);
    table.run(40 * 20);
    let content = Arc::clone(&table.world.content);
    let mut again = World::from_json(content, &table.world.to_json()).unwrap();
    for _ in 0..40 * 20 {
        table.world.step();
        again.step();
    }
    assert_eq!(again.to_json(), table.world.to_json());
}

fn cart_table() -> Table {
    cart_table_in(bare())
}

fn cart_table_in(content: Content) -> Table {
    let mut table = Table::new(content);
    table.belts(BELT, &[(1, 5), (2, 5)]);
    table.place(planner::cart(Cell::new(3, 5), Cell::new(24, 9), 0));
    // The cart ends far from its gates; one belt leads back below both.
    table.belts(BELT, &[(26, 9), (27, 9), (27, 3), (8, 3), (8, 1)]);
    table.belts(BELT, &[(16, 2), (16, 1)]);
    let rule = to_flight(&table.world.content, "GG");
    table.place(vec![
        at(PartKind::Reader, 2, 5, Dir::East),
        at(PartKind::Diverter, 16, 3, Dir::West).with_rule(rule),
    ]);
    table
}

#[test]
fn a_cart_carries_bags_over_everything() {
    let mut table = cart_table();
    table.open();
    table.run_day();
    assert_eq!((table.delivered("PH"), table.delivered("GG"), table.lost()), (26, 24, vec![]));
}

#[test]
fn the_picture_knows_how_far_each_cart_has_come() {
    let mut table = cart_table();
    table.open();
    let mut snapshot = Snapshot::default();
    let mut ways = Vec::new();
    for _ in 0..200 * TICKS_PER_SECOND {
        table.run(1);
        snapshot.build(&table.world, &Look::default(), Window::EVERYTHING);
        if let [x, y, now, was, ..] = snapshot.riders[..] {
            assert_eq!((x, y), (3.0, 5.0));
            ways.push((was, now));
        }
        if ways.len() == 20 {
            break;
        }
    }
    assert!(ways.len() == 20, "{} looks at a cart", ways.len());
    assert!(ways.iter().all(|(was, now)| 0.0 <= *was && was <= now && *now <= 1.0));
    assert!(ways.windows(2).all(|pair| pair[0].1 == pair[1].0), "no step is left out");
}

#[test]
fn a_tunnel_lets_nothing_across_but_a_cart() {
    let mut content = bare();
    content.airport.tunnels = vec![Area { x: 10, y: 4, w: 2, h: 10 }];
    let mut table = cart_table_in(content);
    let belt = edit(vec![at(BELT, 10, 8, Dir::East)]);
    assert_eq!(table.world.check(&belt), Err(CommandError::Tunnel));
    let half = edit(planner::cart(Cell::new(5, 8), Cell::new(11, 8), 0));
    assert_eq!(table.world.check(&half), Err(CommandError::Tunnel));
    table.open();
    table.run_day();
    assert_eq!((table.delivered("PH"), table.delivered("GG"), table.lost()), (26, 24, vec![]));
}

#[test]
fn a_cart_is_built_and_removed_as_a_pair() {
    let mut table = cart_table();
    let alone = planner::cart(Cell::new(3, 8), Cell::new(20, 11), 0).remove(0);
    assert_eq!(table.world.check(&edit(vec![alone])), Err(CommandError::NoPartner));
    let near = planner::cart(Cell::new(3, 8), Cell::new(5, 8), 0);
    assert_eq!(table.world.check(&edit(near)), Err(CommandError::NoPartner));
    let money = table.world.books.money;
    let remove = vec![Cell::new(24, 9)];
    table.world.apply(Command::Edit { remove, place: Vec::new() }).unwrap();
    assert!(table.world.layout.at(Cell::new(3, 5)).is_none());
    assert_eq!(table.world.books.money, money + 800);
    table.world.apply(Command::Undo).unwrap();
    assert_eq!(table.world.layout.count(PartKind::CartEnd), 1);
}

#[test]
fn copies_of_a_cart_point_at_each_other() {
    let pair = planner::cart(Cell::new(3, 5), Cell::new(20, 9), 1);
    let copy = planner::moved(&pair, Cell::new(3, 5), Cell::new(6, 7), 1);
    assert_eq!(copy[0].partner(), Some(copy[1].cell));
    assert_eq!(copy[1].partner(), Some(copy[0].cell));
    assert_eq!(copy[1].cell, Cell::new(2, 24));
    assert!(planner::moved(&pair[..1], Cell::new(3, 5), Cell::new(6, 7), 0).is_empty());
}

#[test]
fn a_big_scanner_looks_without_stopping() {
    let through = |kind: PartKind| {
        let mut content = bare();
        content.airport.security = true;
        let busy = flight(&mut content, "PH");
        busy.checkin = (1, 20);
        busy.bags = 60;
        let mut table = Table::new(content);
        table.belts(PartKind::FastBelt, &[(1, 5), (18, 5)]);
        table.place(vec![at(kind, 4, 5, Dir::East), at(PartKind::LostFound, 19, 5, Dir::East)]);
        table.open();
        table.run_until(|world| world.flights.get(0).next == 60 && world.queues[0].is_empty());
        table.world.flights.now
    };
    assert!(through(PartKind::BigScanner) + 100 < through(PartKind::Scanner));
}

#[test]
fn a_goods_lift_takes_four_bags_at_once() {
    let day = |kind: PartKind| {
        let mut content = bare();
        content.airport.floors = 2;
        let mut upper = content.airport.parcels[0].clone();
        upper.id = "upstairs".into();
        upper.area = Area { y: sim::grid::UPSTAIRS, ..upper.area };
        content.airport.parcels.push(upper);
        let busy = flight(&mut content, "PH");
        busy.checkin = (1, 20);
        busy.bags = 60;
        let mut table = Table::new(content);
        table.belts(PartKind::FastBelt, &[(1, 5), (3, 5)]);
        table.place(vec![at(kind, 4, 5, Dir::East)]);
        let after = Cell::new(6, 5).other_floor();
        table.belts(PartKind::FastBelt, &[(6, after.y), (20, after.y)]);
        table.open();
        table.run(24 * 20);
        table.world.queues[0].len()
    };
    assert!(day(PartKind::GoodsLift) + 10 < day(PartKind::Lift));
}

#[test]
fn high_machines_do_not_fit_under_low_pipes() {
    let mut content = bare();
    content.airport.low.push(Area { x: 6, y: 1, w: 5, h: 6 });
    let table = Table::new(content);
    let rack = |y| edit(vec![at(PartKind::Store, 8, y, Dir::North)]);
    assert_eq!(table.world.check(&rack(5)), Err(CommandError::TooLow));
    assert_eq!(table.world.check(&rack(11)), Ok(()));
    assert_eq!(table.world.check(&edit(belts(BELT, &[(8, 5), (8, 1)]))), Ok(()));
}

#[test]
fn there_is_only_one_of_some_machines() {
    let mut content = bare();
    content.airport.most.insert(PartKind::Reader, 1);
    let mut table = Table::new(content);
    let reader = |x| edit(vec![at(PartKind::Reader, x, 9, Dir::East)]);
    table.world.apply(reader(4)).unwrap();
    assert_eq!(table.world.check(&reader(6)), Err(CommandError::OnlyOne));
    // Changing what is there does not need more.
    assert_eq!(table.world.check(&edit(vec![at(PartKind::Reader, 4, 9, Dir::North)])), Ok(()));
}

/// A belt to PH with a loop that carries nothing, and `limit` for everything.
fn with_fuse(limit: u32) -> Table {
    let mut content = bare();
    content.airport.power = Some(limit);
    let mut table = Table::new(content);
    table.belts(BELT, &[(1, 5), (8, 5), (8, 1)]);
    table.place(planner::ring(Cell::new(12, 8), Cell::new(18, 12), true));
    table.open();
    table
}

#[test]
fn only_what_works_draws_power() {
    let mut table = with_fuse(1000);
    table.run_day();
    let fuse = table.world.fuse;
    // Twelve belts at two each. The empty loop stands still.
    assert!(fuse.peak > 0 && fuse.peak <= 26, "{fuse:?}");
    assert_eq!(fuse.blown, 0);
}

#[test]
fn too_much_at_once_blows_the_fuse_and_says_so() {
    let mut table = with_fuse(8);
    table.run_day();
    assert!(table.world.fuse.blown > 0);
    let report = table.world.report().unwrap();
    let dark = report.damages.iter().find(|damage| damage.why.cause == Cause::FuseBlown);
    assert!(dark.is_some(), "{:?}", report.damages);
}

#[test]
fn the_power_comes_back_after_a_while_and_the_bags_go_on() {
    let mut table = with_fuse(8);
    table.run_day();
    let is_out = |event: &&Event| matches!(event, Event::FuseBlown { .. });
    let outs = table.events.iter().filter(is_out).count();
    let backs = table.events.iter().filter(|event| **event == Event::PowerBack).count();
    assert!(outs > 0 && outs - backs <= 1, "{outs} times out, {backs} times back");
    assert!(table.delivered("PH") > 0);
}

#[test]
fn every_contract_brings_its_share_of_the_power() {
    let mut content = bare();
    content.airport.power = Some(1000);
    content.airport.first_power = Some(200);
    let mut world = Table::new(content).world;
    let goal = world.content.airport.goal as usize;
    let mut before = 0;
    let contracts: Vec<String> =
        world.content.airport.contracts.iter().map(|contract| contract.id.clone()).collect();
    for id in contracts.into_iter().filter(|id| id != "first_light") {
        let (signed, limit) = (world.books.signed.len(), world.power_limit().unwrap());
        assert_eq!(limit == 200, signed == 1);
        assert_eq!(limit == 1000, signed >= goal, "{signed} contracts");
        assert!(limit > before || signed > goal);
        before = limit;
        world.books.offers = vec![id.clone()];
        world.apply(Command::SignContract { contract: id }).unwrap();
    }
}

/// PH is called 20 seconds before it opens.
fn late_call() -> Content {
    let mut content = bare();
    flight(&mut content, "PH").announce = Some(10);
    content
}

#[test]
fn the_gate_of_a_late_call_is_secret_and_a_rule_by_gate_follows_it() {
    let mut stands = std::collections::BTreeSet::new();
    for seed in 1..=8 {
        let mut content = late_call();
        let ph = flight(&mut content, "PH");
        (ph.checkin, ph.open) = ((1, 8), 24);
        let mut table = Table { world: World::new(Arc::new(content), seed), events: Vec::new() };
        table.belts(BELT, &[(1, 5), (2, 5), (2, 8), (40, 8), (40, 1)]);
        let mut place =
            vec![at(PartKind::Reader, 2, 6, Dir::South), at(PartKind::Tower, 3, 8, Dir::East)];
        for (stand, x) in [(0, 8), (1, 16), (2, 24), (3, 32)] {
            place.push(
                at(PartKind::Diverter, x, 8, Dir::East)
                    .mirrored(true)
                    .with_rule(Rule::gates(vec![stand])),
            );
            table.belts(BELT, &[(x, 7), (x, 1)]);
        }
        table.place(place);
        table.open();
        table.run(13 * 20);
        assert_eq!(table.world.flights.known_gate(0), None);
        table.run(2 * 20);
        let gate = table.world.flights.known_gate(0).unwrap();
        assert!(table.events.contains(&Event::GateCalled { flight: 0, stand: gate }));
        stands.insert(gate);
        table.run_day();
        assert_eq!((table.delivered("PH"), table.lost()), (26, vec![]), "gate {gate}");
    }
    assert!(stands.len() > 2, "{stands:?}");
}

#[test]
fn a_flight_with_a_late_call_cannot_be_moved() {
    let table = Table::new(late_call());
    let go = Command::MoveFlight { flight: 0, stand: 3 };
    assert_eq!(table.world.check(&go), Err(CommandError::GateFixed));
}

#[test]
fn connecting_bags_come_in_at_the_hatch_and_were_screened_before() {
    let mut content = bare();
    content.airport.security = true;
    content.airport.sources.push(Opening {
        id: "hatch".into(),
        cell: Cell::new(12, 0),
        dir: Dir::South,
        hatch: true,
        reclaim: false,
    });
    let hatch = content.airport.sources.len() as u8 - 1;
    let ph = flight(&mut content, "PH");
    ph.transfers = vec![Transfer { source: hatch, at: 50, bags: 12 }];
    ph.bags = 1;
    let mut table = Table::new(content);
    table.belts(BELT, &[(12, 1), (12, 3), (8, 3), (8, 1)]);
    table.open();
    table.run_day();
    assert_eq!(table.delivered("PH"), 12);
}

/// A plane from the south lands on the apron, and its bags go to the family by the west wall.
fn coming_home() -> Content {
    let mut content = bare();
    let opening = |id: &str, cell: Cell, dir: Dir, hatch: bool| Opening {
        id: id.into(),
        cell,
        dir,
        hatch,
        reclaim: !hatch,
    };
    let airport = &mut content.airport;
    airport.sources.push(opening("hatch", Cell::new(12, 0), Dir::South, true));
    airport.piers = vec![(0..airport.stands.len() as u8).collect()];
    for (id, y) in [("family_1", 9), ("family_2", 11)] {
        airport.piers.push(Vec::new());
        airport.stands.push(opening(id, Cell::new(0, y), Dir::West, false));
    }
    let families = airport.stands.len() as u8 - 2;
    airport.piers.retain(|pier| !pier.is_empty());
    airport.piers.push(vec![families, families + 1]);
    let hatch = airport.sources.len() as u8 - 1;
    let ph = flight(&mut content, "PH");
    (ph.source, ph.stand, ph.bags) = (hatch, families, 20);
    (ph.checkin, ph.open, ph.close) = ((50, 58), 50, 110);
    content
}

#[test]
fn who_comes_home_gets_the_bags_from_the_hatch() {
    let content = coming_home();
    let family = content.airport.stands.len() as u8 - 2;
    let mut table = Table::new(content);
    assert!(table.world.flights.get(0).homeward);
    assert_eq!(table.world.flights.get(0).stand, family, "nobody sends a family to a gate");
    table.belts(BELT, &[(12, 1), (12, 9), (1, 9)]);
    table.open();
    table.run_day();
    assert_eq!(table.delivered("PH"), 20);
}

#[test]
fn a_family_waits_at_the_other_opening_but_never_at_a_gate() {
    let content = coming_home();
    let family = content.airport.stands.len() as u8 - 2;
    let table = Table::new(content);
    let go = |stand: u8| table.world.check(&Command::MoveFlight { flight: 0, stand });
    assert_eq!(go(0), Err(CommandError::WrongDoor));
    assert_eq!(go(family + 1), Ok(()));
}
