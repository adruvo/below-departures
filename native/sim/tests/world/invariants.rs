//! Properties that hold for any plan and any sequence of edits.

use std::sync::Arc;

use crate::table::{at, bare, content, to_flight};
use proptest::prelude::*;
use sim::bag::BagKind;
use sim::grid::{Area, Cell, Dir, UPSTAIRS};
use sim::hold::Until;
use sim::incident::Troubles;
use sim::order::Order;
use sim::part::{Config, PartKind, PartSpec, Side};
use sim::planner;
use sim::rule::{Condition, Rule, Status};
use sim::save::LoadError;
use sim::wish::Wish;
use sim::world::{Time, World};
use sim::{Command, CommandError};

const KINDS: [PartKind; 19] = [
    PartKind::Belt,
    PartKind::FastBelt,
    PartKind::ExpressBelt,
    PartKind::Crossing,
    PartKind::Splitter,
    PartKind::Reader,
    PartKind::Diverter,
    PartKind::Scanner,
    PartKind::SecondLook,
    PartKind::Store,
    PartKind::SorterExit,
    PartKind::LostFound,
    PartKind::Lift,
    PartKind::Spiral,
    PartKind::Tower,
    PartKind::BigScanner,
    PartKind::GoodsLift,
    PartKind::HoldBar,
    PartKind::FoilWrapper,
];

/// A step of a player who has no plan at all.
#[derive(Clone, Debug)]
enum Whim {
    Drag {
        kind: PartKind,
        from: Cell,
        to: Cell,
        bend: bool,
    },
    Machine {
        kind: PartKind,
        cell: Cell,
        dir: Dir,
        mirror: bool,
    },
    Cart {
        from: Cell,
        to: Cell,
        turns: usize,
    },
    Lead {
        cell: Cell,
        seconds: u32,
    },
    /// For the first bar there is.
    Hold {
        until: Until,
    },
    Ring {
        from: Cell,
        to: Cell,
        clockwise: bool,
    },
    Remove {
        cells: Vec<Cell>,
    },
    First {
        cell: Cell,
        side: Option<Side>,
    },
    Rule {
        cell: Cell,
        rule: Rule,
    },
    Undo,
    Redo,
    Wait {
        ticks: u32,
    },
}

/// A corner of the pit around the check-in openings and two chutes, so that things meet. Now and
/// then the same corner on the floor above.
fn cell() -> impl Strategy<Value = Cell> {
    let floor = prop_oneof![3 => Just(0), 1 => Just(UPSTAIRS)];
    (1i16..18, 1i16..14, floor).prop_map(|(x, y, floor)| Cell::new(x, y + floor))
}

fn until() -> impl Strategy<Value = Until> {
    prop_oneof![
        (1u32..12).prop_map(Until::Bags),
        (0u32..300).prop_map(Until::Hour),
        (0u8..3).prop_map(Until::Gate),
        cell().prop_map(Until::Field),
        (0u32..100).prop_map(Until::Fuse),
    ]
}

/// `cell`, on the floor where `other` is. A drag stays on one floor.
fn beside(other: Cell, cell: Cell) -> Cell {
    if other.is_upstairs() == cell.is_upstairs() { cell } else { cell.other_floor() }
}

fn dir() -> impl Strategy<Value = Dir> {
    prop::sample::select(Dir::ALL.to_vec())
}

fn rule() -> impl Strategy<Value = Rule> {
    let condition = prop_oneof![
        Just(Condition::None),
        (0u8..2).prop_map(|flight| Condition::Flight { flights: vec![flight] }),
        (0u8..3).prop_map(|gate| Condition::Gate { gates: vec![gate] }),
        Just(Condition::Status { status: Status::Unread }),
        Just(Condition::Status { status: Status::Late }),
        (10u32..60).prop_map(|seconds| Condition::TimeLeft { seconds }),
    ];
    (condition, any::<bool>(), any::<bool>()).prop_map(|(condition, except, full)| Rule {
        condition,
        except,
        full,
    })
}

fn whim() -> impl Strategy<Value = Whim> {
    let belt = prop::sample::select(KINDS[..3].to_vec());
    let machine = prop::sample::select(KINDS[3..].to_vec());
    let side = prop::option::of(prop::sample::select(vec![
        Side::Back,
        Side::Left,
        Side::Right,
        Side::Front,
    ]));
    prop_oneof![
        6 => (belt, cell(), cell(), any::<bool>())
            .prop_map(|(kind, from, to, bend)| Whim::Drag { kind, from, to, bend }),
        6 => (machine, cell(), dir(), any::<bool>())
            .prop_map(|(kind, cell, dir, mirror)| Whim::Machine { kind, cell, dir, mirror }),
        1 => (cell(), cell(), any::<bool>())
            .prop_map(|(from, to, clockwise)| Whim::Ring { from, to, clockwise }),
        2 => (cell(), cell(), 0usize..4)
            .prop_map(|(from, to, turns)| Whim::Cart { from, to, turns }),
        1 => until().prop_map(|until| Whim::Hold { until }),
        1 => (cell(), 0u32..70).prop_map(|(cell, seconds)| Whim::Lead { cell, seconds }),
        2 => prop::collection::vec(cell(), 1..6).prop_map(|cells| Whim::Remove { cells }),
        1 => (cell(), side).prop_map(|(cell, side)| Whim::First { cell, side }),
        2 => (cell(), rule()).prop_map(|(cell, rule)| Whim::Rule { cell, rule }),
        1 => Just(Whim::Undo),
        1 => Just(Whim::Redo),
        5 => (1u32..120).prop_map(|ticks| Whim::Wait { ticks }),
    ]
}

/// Tries the whim. A refused command must change nothing, which the audit would notice.
fn follow(world: &mut World, whim: &Whim) {
    let command = match whim {
        Whim::Drag { kind, from, to, bend } => {
            let path = planner::route(*from, beside(*from, *to), *bend);
            let place = planner::belts(&world.layout, *kind, &path, Dir::East);
            Command::Edit { remove: Vec::new(), place }
        }
        Whim::Machine { kind, cell, dir, mirror } => {
            let place = vec![planner::machine(&world.layout, *kind, *cell, *dir, *mirror)];
            Command::Edit { remove: Vec::new(), place }
        }
        Whim::Ring { from, to, clockwise } => {
            let place = planner::ring(*from, beside(*from, *to), *clockwise);
            Command::Edit { remove: Vec::new(), place }
        }
        Whim::Cart { from, to, turns } => {
            let place = planner::cart(*from, beside(*from, *to), *turns);
            Command::Edit { remove: Vec::new(), place }
        }
        Whim::Lead { cell, seconds } => {
            let config = match seconds % 3 {
                0 => Config::Lead(*seconds),
                1 => Config::Order { lead: *seconds, order: Order::First(BagKind::Cabin) },
                _ => Config::Order { lead: *seconds, order: Order::Last(BagKind::Trolley) },
            };
            Command::Configure { cell: *cell, config }
        }
        Whim::Hold { until } => {
            let bars = world.layout.sorted_where(|spec| spec.kind == PartKind::HoldBar);
            let first = bars.first().map(|id| world.layout.part(*id).spec.cell);
            let cell = first.unwrap_or_default();
            Command::Configure { cell, config: Config::Hold(*until) }
        }
        Whim::Remove { cells } => {
            let there = |cell: &Cell| world.layout.at(*cell).is_some();
            let remove = cells.iter().copied().filter(there).collect();
            Command::Edit { remove, place: Vec::new() }
        }
        Whim::First { cell, side } => {
            Command::Configure { cell: *cell, config: Config::First(*side) }
        }
        Whim::Rule { cell, rule } => {
            Command::Configure { cell: *cell, config: Config::Rule(rule.clone()) }
        }
        Whim::Undo => Command::Undo,
        Whim::Redo => Command::Redo,
        Whim::Wait { ticks } => {
            for _ in 0..*ticks {
                world.step();
            }
            return;
        }
    };
    let _ = world.apply(command);
}

/// Busy flights from both halls, one of them early enough to fill the belts.
fn busy(security: bool) -> World {
    busy_with(security, None)
}

/// The same, and the airline of both would like to see something.
fn busy_with(security: bool, wish: Option<Wish>) -> World {
    let mut content = bare();
    content.airport.contracts[0].wish = wish;
    content.airport.glass = [(5, 5), (12, 5), (17, 4), (4, 12), (15, 11), (9, 8)]
        .map(|(x, y)| Cell::new(x, y))
        .to_vec();
    content.airport.security = security;
    content.airport.floors = 2;
    let kinds = vec!["motor".to_owned()];
    content.airport.troubles = Some(Troubles { from_day: 1, every: 1, kinds });
    let mut upper = content.airport.parcels[0].clone();
    upper.id = "upstairs".into();
    upper.area = Area { y: UPSTAIRS, ..upper.area };
    content.airport.parcels.push(upper);
    for (code, source) in [("PH", 0), ("GG", 1)] {
        let flight = crate::table::flight(&mut content, code);
        flight.source = source;
        flight.checkin = (1, 50);
        flight.bags = 150;
        flight.mix.insert(BagKind::Skis, 1);
    }
    let mut world = World::new(Arc::new(content), 5);
    // Two full belts winding through the whole corner, so that every edit meets bags.
    let mut place =
        crate::table::belts(PartKind::Belt, &[(1, 5), (17, 5), (17, 3), (8, 3), (8, 1)]);
    place.extend(crate::table::belts(
        PartKind::FastBelt,
        &[(1, 12), (15, 12), (15, 10), (3, 10), (3, 8), (16, 8), (16, 6), (2, 6)],
    ));
    world.apply(Command::Edit { remove: Vec::new(), place }).unwrap();
    world.apply(Command::OpenDay).unwrap();
    run(&mut world, 500);
    world
}

fn wish() -> impl Strategy<Value = Wish> {
    let bag = BagKind::Skis;
    let strip = Area { x: 10, y: 9, w: 4, h: 5 };
    prop::sample::select(vec![
        Wish::Window {},
        Wish::Dim { most: 60 },
        Wish::Teams { bags: 5, percent: 50 },
        Wish::Hush { area: strip, from: 20, to: 40 },
        Wish::Show { from: 1, to: 60 },
        Wish::Walk {},
        Wish::Together { percent: 90, seconds: 20 },
        Wish::NeckAndNeck { percent: 50, seconds: 5 },
        Wish::Prompt { seconds: 30 },
        Wish::FirstIn { bag, percent: 90 },
        Wish::KidGloves { pushes: 1 },
        Wish::LastIn { bag, percent: 10 },
        Wish::Silence { from: 20, to: 40, percent: 10 },
        Wish::Thrifty { most: 20 },
        Wish::OffLimits { strip },
        Wish::Spread { percent: 60 },
        Wish::Lap {},
        Wish::Pairs { bags: [BagKind::Trolley, bag], percent: 5 },
        Wish::Ride { fields: 8 },
        Wish::NeverStill { seconds: 5 },
    ])
}

/// A save without anything a wish adds to it.
fn without_wishes(world: &World) -> serde_json::Value {
    let mut save = serde_json::to_value(world.save()).unwrap();
    save.as_object_mut().unwrap().remove("wishes");
    for bag in save["bags"].as_array_mut().unwrap() {
        bag.as_object_mut().unwrap().remove("trace");
    }
    for contract in save["books"]["report"]["contracts"].as_array_mut().into_iter().flatten() {
        contract.as_object_mut().unwrap().remove("wish");
    }
    save
}

fn state(world: &World) -> String {
    world.to_json()
}

/// Compares two worlds and shows only where they differ.
fn same(a: &World, b: &World) -> Result<(), String> {
    let (a, b) = (state(a), state(b));
    let Some(at) = a.bytes().zip(b.bytes()).position(|(a, b)| a != b) else {
        return if a.len() == b.len() { Ok(()) } else { Err("one is longer".into()) };
    };
    let part = |text: &str| text[at.saturating_sub(90)..(at + 60).min(text.len())].to_owned();
    Err(format!("{}\n{}", part(&a), part(&b)))
}

fn run(world: &mut World, ticks: u32) {
    for _ in 0..ticks {
        world.step();
    }
}

proptest! {
    #[test]
    fn no_bag_is_ever_lost_or_doubled(
        whims in prop::collection::vec(whim(), 1..60),
        security in any::<bool>(),
    ) {
        let mut world = busy(security);
        for whim in &whims {
            follow(&mut world, whim);
            if let Err(problem) = world.audit() {
                prop_assert!(false, "after {whim:?}: {problem}");
            }
        }
        run(&mut world, 200);
        prop_assert_eq!(world.audit(), Ok(()));
    }

    #[test]
    fn a_plan_works_the_same_however_it_was_built(
        whims in prop::collection::vec(whim(), 1..50),
    ) {
        let mut edited = busy(false);
        for whim in &whims {
            follow(&mut edited, whim);
        }
        let mut rebuilt = edited.clone();
        rebuilt.assemble_all();
        prop_assert_eq!(same(&edited, &rebuilt), Ok(()));
        run(&mut edited, 300);
        run(&mut rebuilt, 300);
        prop_assert_eq!(same(&edited, &rebuilt), Ok(()));
    }

    #[test]
    fn a_loaded_game_goes_on_exactly_like_the_saved_one(
        whims in prop::collection::vec(whim(), 1..50),
    ) {
        let mut world = busy(true);
        for whim in &whims {
            follow(&mut world, whim);
        }
        let text = state(&world);
        let mut loaded = World::from_json(Arc::clone(&world.content), &text).unwrap();
        prop_assert_eq!(same(&loaded, &world), Ok(()));
        run(&mut world, 300);
        run(&mut loaded, 300);
        prop_assert_eq!(same(&loaded, &world), Ok(()));
    }

    #[test]
    fn a_wish_changes_nothing_and_goes_on_after_loading(
        whims in prop::collection::vec(whim(), 1..40),
        wish in wish(),
    ) {
        let mut plain = busy(false);
        let mut wished = busy_with(false, Some(wish));
        for whim in &whims {
            follow(&mut plain, whim);
            follow(&mut wished, whim);
        }
        let mut loaded =
            World::from_json(Arc::clone(&wished.content), &state(&wished)).unwrap();
        prop_assert_eq!(same(&loaded, &wished), Ok(()));
        for world in [&mut plain, &mut wished, &mut loaded] {
            world.run_until(4000);
        }
        prop_assert_eq!(same(&loaded, &wished), Ok(()));
        prop_assert!(plain.report().is_some());
        prop_assert!(wished.report().unwrap().contracts[0].wish.is_some());
        prop_assert_eq!(without_wishes(&wished), serde_json::to_value(plain.save()).unwrap());
    }

    #[test]
    fn a_replay_ends_where_the_run_ended(whims in prop::collection::vec(whim(), 1..40)) {
        let mut world = busy(false);
        for whim in &whims {
            follow(&mut world, whim);
        }
        let content = Arc::clone(&world.content);
        let text = serde_json::to_string(&world.replay()).unwrap();
        let replay: sim::replay::Replay = serde_json::from_str(&text).unwrap();
        let again = replay.run(content).unwrap();
        prop_assert_eq!(same(&again, &world), Ok(()));
    }

    #[test]
    fn undo_brings_the_plan_and_the_money_back(whims in prop::collection::vec(whim(), 1..30)) {
        let mut world = busy(false);
        let plan = |world: &World| {
            let specs: Vec<PartSpec> = world
                .layout
                .sorted_ids()
                .into_iter()
                .map(|id| world.layout.part(id).spec.clone())
                .collect();
            specs
        };
        let mut before = plan(&world);
        before.retain(|spec| spec.kind.is_fixed());
        let mut steps = 0;
        for whim in &whims {
            match whim {
                Whim::Undo | Whim::Redo | Whim::Wait { .. } => {}
                _ => follow(&mut world, whim),
            }
        }
        let (after, money) = (plan(&world), world.books.money);
        while world.apply(Command::Undo).is_ok() {
            steps += 1;
        }
        prop_assert_eq!(world.check(&Command::Undo), Err(CommandError::NothingToUndo));
        prop_assert_eq!(plan(&world), before);
        let today = &world.books.today;
        let earned = world.content.airport.money + today.income - today.fines;
        prop_assert_eq!(world.books.money, earned);
        for _ in 0..steps {
            prop_assert_eq!(world.apply(Command::Redo), Ok(()));
        }
        prop_assert_eq!(plan(&world), after);
        prop_assert_eq!(world.books.money, money);
    }
}

#[test]
fn broken_saves_are_refused_not_loaded() {
    let mut world = busy(false);
    run(&mut world, 300);
    let content = Arc::clone(&world.content);
    let good = world.save();
    let load =
        |save: sim::save::Save| World::load(Arc::clone(&content), save).map(|_| ()).unwrap_err();
    let mut doubled = good.clone();
    doubled.queues[0].push(0);
    doubled.queues[0].push(0);
    assert_eq!(load(doubled), LoadError::Damaged("a bag is in two places"));
    let mut missing = good.clone();
    missing.lines.clear();
    missing.queues.iter_mut().for_each(Vec::clear);
    assert_eq!(load(missing), LoadError::Damaged("bags without a place"));
    let mut nowhere = good.clone();
    nowhere.flights.values_mut().for_each(|flight| flight.stand = 200);
    assert_eq!(load(nowhere), LoadError::Damaged("stands"));
    let mut unknown = good.clone();
    unknown.bags[0].flight = 200;
    assert_eq!(load(unknown), LoadError::Damaged("flights"));
    let mut moved = good.clone();
    let next = (moved.bags[0].flight + 1) % 2;
    moved.bags[0].flight = next;
    assert!(matches!(load(moved), LoadError::Uncounted(_)));
    let mut elsewhere = good.clone();
    elsewhere.airport = "moon".into();
    assert_eq!(load(elsewhere), LoadError::WrongAirport);
    let mut overlapping = good.clone();
    let copy = overlapping.parts[0].clone();
    overlapping.parts.push(copy.clone());
    overlapping.parts.last_mut().unwrap().spec.dir = copy.spec.dir.back();
    assert_eq!(load(overlapping), LoadError::Damaged("parts overlap"));
    let version = format!("\"version\":{}", sim::save::VERSION);
    let newer = world.to_json().replacen(&version, "\"version\":99", 1);
    let error = World::from_json(Arc::clone(&content), &newer).map(|_| ()).unwrap_err();
    assert_eq!(error, LoadError::TooNew(99));
    assert!(matches!(
        World::from_json(content, "{").map(|_| ()).unwrap_err(),
        LoadError::Unreadable(_)
    ));
}

#[test]
fn a_whole_game_survives_a_save_every_night() {
    let content = Arc::new(content("puddleton"));
    let mut world = World::new(Arc::clone(&content), 9);
    let rule = to_flight(&content, "PH");
    let fix = at(PartKind::Diverter, 8, 5, Dir::East).mirrored(true).with_rule(rule);
    world.apply(Command::Edit { remove: vec![], place: vec![fix] }).unwrap();
    for _ in 0..4 {
        world = World::from_json(Arc::clone(&content), &world.to_json()).unwrap();
        if let Some(offer) = world.books.offers.first().cloned() {
            world.apply(Command::SignContract { contract: offer }).unwrap();
        }
        world.apply(Command::OpenDay).unwrap();
        while world.time == Time::Day {
            world.step();
        }
    }
    assert_eq!(world.books.day, 5);
    assert!(world.report().is_some());
}

#[test]
fn a_save_from_before_the_new_floors_keeps_the_career() {
    let content = Arc::new(content("puddleton"));
    let old = include_str!("../fixtures/airport_v1.json");
    let mut world = World::from_json(Arc::clone(&content), old).unwrap();
    assert_eq!((world.books.day, world.time), (12, Time::Night));
    assert!(world.books.money > 5126 + 5000, "the old machine is paid back");
    assert_eq!(world.books.stamps, 11, "all stamps are there to spend again");
    assert!(world.books.signed.len() > 5 && world.flights.active().count() > 5);
    assert!(world.layout.iter().all(|(_, part)| part.spec.kind.is_fixed()));
    assert_eq!(world.apply(Command::OpenDay), Ok(()));
    let again = World::from_json(content, &world.to_json()).unwrap();
    assert_eq!(same(&again, &world), Ok(()));
}

#[test]
fn a_save_of_a_floor_with_new_tunnels_keeps_the_career_and_pays_for_the_machine() {
    let content = Arc::new(content("dune_gate"));
    let mut world = World::new(Arc::clone(&content), 3);
    let tower = at(PartKind::Tower, 4, 8, Dir::East);
    world.apply(Command::Edit { remove: vec![], place: vec![tower.clone()] }).unwrap();
    let before = |world: &World| {
        let mut file: serde_json::Value = serde_json::from_str(&world.to_json()).unwrap();
        let table = file.as_object_mut().unwrap();
        ["names", "revision", "land", "works"].iter().for_each(|new| {
            table.remove(*new);
        });
        table.insert("version".into(), 3.into());
        table.insert("parcels".into(), world.layout.owned_parcels().into());
        file.to_string()
    };
    let old = World::from_json(Arc::clone(&content), &before(&world)).unwrap();
    assert_eq!(old.settled.map(|settled| settled.parts), Some(1));
    assert_eq!(old.books.money, content.airport.money);
    assert!(old.layout.part_at(tower.cell).is_none());

    // Where the floor is the same the machine still stands.
    let content = Arc::new(crate::table::content("aurora_north"));
    let mut world = World::new(Arc::clone(&content), 3);
    world.apply(Command::Edit { remove: vec![], place: vec![tower.clone()] }).unwrap();
    let old = World::from_json(content, &before(&world)).unwrap();
    assert_eq!(old.settled, None);
    assert!(old.layout.part_at(tower.cell).is_some());
}
