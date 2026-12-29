//! The box machine: twelve bags of one flight become one box, and the box is one thing on the belt.

use crate::care::only;
use crate::table::{Table, at, bare, flight, to_flight};
use sim::Command;
use sim::bag::BagKind;
use sim::content::Content;
use sim::event::{Loss, MotionKind};
use sim::grid::{Cell, Dir};
use sim::node::BOX_BAGS;
use sim::part::PartKind;
use sim::units::TILE;
use sim::world::World;

const BELT: PartKind = PartKind::Belt;
const MACHINE: Cell = Cell::new(4, 5);

/// Bags that all wait below when their door opens, for as long as it says.
fn short_door(kind: BagKind, bags: u32, open: u32) -> Content {
    let mut content = only(kind, bags);
    let ph = flight(&mut content, "PH");
    (ph.checkin, ph.open, ph.close) = ((5, 80), 200, 200 + open);
    content
}

/// From the hall to the gate, with a machine on the way or without.
fn hall(content: Content, has_machine: bool) -> Table {
    let mut table = Table::new(content);
    table.belts(BELT, &[(1, 5), (8, 5), (8, 1)]);
    if has_machine {
        table.place(vec![at(PartKind::BoxMachine, MACHINE.x, MACHINE.y, Dir::East)]);
    }
    table
}

fn boxes(world: &World) -> Vec<u32> {
    let bags = world.bags.ids().map(|id| world.bags.get(id)).filter(|bag| bag.is_box());
    bags.map(|bag| bag.count()).collect()
}

#[test]
fn a_door_that_is_too_short_for_bags_is_long_enough_for_boxes() {
    let delivered = |has_machine| {
        let mut table = hall(short_door(BagKind::Trolley, 60, 8), has_machine);
        table.open();
        table.run_day();
        table.delivered("PH")
    };
    assert_eq!(delivered(true), 60);
    assert!(delivered(false) < 40, "{} without a box", delivered(false));
}

#[test]
fn twelve_bags_are_one_box_and_one_field_of_a_belt() {
    let mut table = hall(short_door(BagKind::Trolley, 60, 8), true);
    table.open();
    table.run(20 * 120);
    assert_eq!(boxes(&table.world), [BOX_BAGS as u32; 5]);
    let queue = table.bags_at(8, 1);
    assert_eq!(queue.iter().map(|bag| bag.length).collect::<Vec<_>>(), [TILE]);
    assert_eq!(table.world.bags.count(), 60);
}

#[test]
fn a_box_that_nobody_fills_closes_after_a_while() {
    let mut table = hall(short_door(BagKind::Trolley, 29, 8), true);
    table.open();
    table.run_until(|world| world.bags.count() == 29 && boxes(world).iter().sum::<u32>() == 29);
    let mut found = boxes(&table.world);
    found.sort_unstable();
    assert_eq!(found, [5, 12, 12]);
}

/// Two flights that check in at one hall at the same time.
fn mixed() -> Content {
    let mut content = bare();
    for code in ["PH", "GG"] {
        let one = flight(&mut content, code);
        (one.checkin, one.open, one.close, one.bags) = ((5, 45), 200, 240, 60);
        one.mix = [(BagKind::Trolley, 1)].into();
    }
    content
}

#[test]
fn another_flight_needs_another_box() {
    let mut table = hall(mixed(), true);
    let _ = table.world.apply(Command::SignContract { contract: "geese".into() });
    table.open();
    table.run(20 * 60);
    let mine = |bag: &sim::bag::Bag| bag.inside.iter().all(|one| one.flight == bag.flight);
    let bags: Vec<_> = table.world.bags.ids().map(|id| table.world.bags.get(id)).collect();
    assert!(bags.iter().all(|bag| mine(bag)), "strangers in one box");
}

#[test]
fn what_does_not_fit_rides_past() {
    let mut table = hall(short_door(BagKind::PetCrate, 12, 30), true);
    table.open();
    table.run(20 * 90);
    assert!(boxes(&table.world).is_empty());
    table.run_day();
    assert_eq!(table.delivered("PH"), 12);
}

#[test]
fn a_box_at_the_wrong_gate_is_twelve_bags_too_many() {
    let mut content = short_door(BagKind::Trolley, 24, 30);
    content.airport.contracts[0].target = 1;
    let mut table = Table::new(content);
    table.belts(BELT, &[(1, 5), (16, 5), (16, 1)]);
    table.place(vec![at(PartKind::BoxMachine, MACHINE.x, MACHINE.y, Dir::East)]);
    table.open();
    table.run_day();
    assert_eq!(table.lost(), [Loss::WrongChute; 24]);
}

#[test]
fn a_box_without_a_belt_is_opened_again() {
    let mut table = hall(short_door(BagKind::Trolley, 24, 8), true);
    table.open();
    table.run(20 * 100);
    assert_eq!(boxes(&table.world), [12, 12]);
    let remove = (1..5).map(|y| Cell::new(8, y)).collect();
    table.world.apply(Command::Edit { remove, place: Vec::new() }).expect("belts can go");
    // The other one stands on the corner, and that is still there.
    assert_eq!((boxes(&table.world), table.world.bags.count()), (vec![12], 24));
    table.belts(BELT, &[(8, 4), (8, 1)]);
    table.run_day();
    assert_eq!(table.delivered("PH"), 24);
}

#[test]
fn boxes_are_in_the_save() {
    let mut table = hall(short_door(BagKind::Trolley, 40, 8), true);
    table.open();
    table.run(20 * 50);
    let saved = table.world.to_json();
    let mut back = World::from_json(table.world.content.clone(), &saved).expect("it loads");
    assert_eq!(back.to_json(), saved);
    for _ in 0..20 * 200 {
        back.step();
        table.world.step();
    }
    assert_eq!(back.to_json(), table.world.to_json());
}

#[test]
fn no_loop_and_no_tower_takes_a_box() {
    let mut table = Table::new(short_door(BagKind::Trolley, 24, 30));
    let rule = to_flight(&table.world.content, "PH");
    table.belts(BELT, &[(1, 5), (9, 5)]);
    table.place(vec![at(PartKind::BoxMachine, 2, 5, Dir::East)]);
    table.place(sim::planner::ring(Cell::new(10, 4), Cell::new(18, 8), true));
    table.place(vec![at(PartKind::SorterExit, 12, 4, Dir::East).mirrored(true).with_rule(rule)]);
    table.open();
    table.run(20 * 120);
    assert_eq!(table.world.network.rings[0].load(), 0);
    let out = |motion: &sim::event::Motion| motion.what == MotionKind::BoxOut;
    assert_eq!(table.world.drain_motions().into_iter().filter(out).count(), 2);
}
