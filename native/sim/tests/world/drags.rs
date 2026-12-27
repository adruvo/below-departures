//! What a drag does on every kind of field: it joins what it began on, stops in front of what is in
//! the way, and says why.

use crate::table::{Table, at, bare, content};
use sim::CommandError;
use sim::command::Command;
use sim::grid::{Cell, Dir};
use sim::part::{PartKind, PartSpec};
use sim::planner::{self, Drag};
use sim::rule::{Condition, Rule};
use sim::world::World;

const BELT: PartKind = PartKind::Belt;

fn drag(world: &World, samples: &[(i16, i16)]) -> Drag {
    let samples: Vec<Cell> = samples.iter().map(|(x, y)| Cell::new(*x, *y)).collect();
    planner::drag(
        &world.layout,
        BELT,
        &planner::trace(&world.layout, &samples, false),
        Dir::East,
        None,
    )
}

fn build(table: &mut Table, drag: Drag) {
    assert_eq!(drag.problem, None);
    table.place(drag.place);
}

fn spec(table: &Table, x: i16, y: i16) -> PartSpec {
    table.world.layout.part_at(Cell::new(x, y)).expect("something stands here").spec.clone()
}

/// The most common move of all: the trunk ends in a bend up to a gate and has to go on.
#[test]
fn a_belt_pulled_on_from_a_bend_makes_a_diverter() {
    let mut table = Table::new(bare());
    table.belts(BELT, &[(1, 5), (8, 5), (8, 1)]);
    let onward = drag(&table.world, &[(8, 5), (16, 5), (16, 1)]);
    assert_eq!(onward.turns, []);
    build(&mut table, onward);
    let corner = spec(&table, 8, 5);
    assert_eq!((corner.kind, corner.dir), (PartKind::Diverter, Dir::East));
    assert_eq!(corner.exit_side().1, Dir::North, "the old way is the side now");
    // Both ways get their bags.
    let ways = corner.exits().into_iter();
    assert!(ways.clone().all(|way| table.world.layout.taker(way).is_some()));
    assert_eq!(ways.count(), 2);
}

#[test]
fn a_belt_pulled_from_a_loop_makes_an_exit() {
    let mut table = Table::new(bare());
    table.place(planner::ring(Cell::new(6, 4), Cell::new(18, 8), true));
    let outward = drag(&table.world, &[(12, 4), (12, 1)]);
    build(&mut table, outward);
    let exit = spec(&table, 12, 4);
    assert_eq!((exit.kind, exit.exit_side().1), (PartKind::SorterExit, Dir::North));
    assert_eq!(table.world.network.rings.len(), 1);
}

/// A machine that only gives something on one side cannot be asked for it on another.
#[test]
fn a_belt_from_the_wrong_side_of_a_machine_says_so() {
    let mut table = Table::new(bare());
    table.place(vec![at(PartKind::Diverter, 6, 5, Dir::East).mirrored(true)]);
    let wrong = drag(&table.world, &[(6, 5), (6, 9)]);
    assert_eq!(wrong.problem, Some(CommandError::NoJoin));
    let right = drag(&table.world, &[(6, 5), (6, 2)]);
    assert_eq!(right.problem, None);
}

#[test]
fn a_belt_ends_in_front_of_a_pillar_and_of_foreign_ground() {
    let mut table = Table::new(content("puddleton"));
    table.world.books.money = 1_000_000;
    let pillar = drag(&table.world, &[(6, 10), (20, 10)]);
    assert_eq!(pillar.stop, Some(CommandError::Pillar));
    assert_eq!(pillar.stop_at, Some(Cell::new(12, 10)), "the player sees which field it is");
    assert_eq!(pillar.place.len(), 6, "up to the field before it");
    build(&mut table, pillar);
    let land = drag(&table.world, &[(24, 8), (34, 8)]);
    assert_eq!(land.stop, Some(CommandError::NoGround));
    assert_eq!(land.place.last().map(|spec| spec.cell), Some(Cell::new(27, 8)));
}

/// "Something is in the way" is only half an answer.
#[test]
fn what_is_in_the_way_has_a_place() {
    let mut table = Table::new(bare());
    table.place(vec![at(PartKind::Scanner, 10, 5, Dir::East)]);
    let into = drag(&table.world, &[(10, 9), (10, 1)]);
    assert_eq!(into.stop, Some(CommandError::InTheWay));
    let field = into.stop_at.expect("it stops somewhere");
    assert_eq!(
        table.world.layout.part_at(field).map(|part| part.spec.kind),
        Some(PartKind::Scanner)
    );
    let free = drag(&table.world, &[(3, 9), (3, 1)]);
    assert_eq!((free.stop, free.stop_at), (None, None));
    let gate = table.world.layout.iter().find(|(_, part)| part.spec.kind.is_fixed());
    let gate = gate.expect("every airport has gates").1.spec.cell;
    let over = [at(PartKind::Store, gate.x, gate.y, Dir::East)];
    assert_eq!(table.world.blocker(&over), Some(gate));
    assert_eq!(table.world.blocker(&[at(BELT, 3, 9, Dir::East)]), None);
}

#[test]
fn belts_that_would_turn_are_known_before_they_do() {
    let mut table = Table::new(bare());
    table.belts(BELT, &[(1, 5), (12, 5)]);
    let across = drag(&table.world, &[(6, 2), (6, 9)]);
    assert_eq!(across.turns, [], "it crosses");
    let along = drag(&table.world, &[(4, 8), (4, 5), (1, 5)]);
    assert!(along.turns.contains(&Cell::new(3, 5)), "{:?}", along.turns);
}

#[test]
fn a_snake_is_one_drag() {
    let mut table = Table::new(bare());
    let snake = [(2, 3), (20, 3), (20, 6), (4, 6), (4, 9), (20, 9), (20, 12), (6, 12)];
    let long = drag(&table.world, &snake);
    build(&mut table, long);
    assert_eq!(table.world.layout.count(BELT), 18 + 3 + 16 + 3 + 16 + 3 + 14 + 1);
    let belts = table.world.layout.iter().filter(|(_, part)| part.spec.kind == BELT);
    let ends = belts.filter(|(_, part)| {
        part.spec.exits().iter().all(|way| table.world.layout.taker(*way).is_none())
    });
    assert_eq!(ends.count(), 1, "one belt from end to end");
}

#[test]
fn a_loop_says_why_it_cannot_be_drawn() {
    let mut table = Table::new(bare());
    let plan = |table: &Table, a: (i16, i16), b: (i16, i16)| {
        let (a, b) = (Cell::new(a.0, a.1), Cell::new(b.0, b.1));
        planner::ring_over(&table.world.layout, a, b, true).problem
    };
    assert_eq!(plan(&table, (6, 4), (14, 4)), Some(CommandError::TooSmall));
    table.place(planner::ring(Cell::new(6, 4), Cell::new(18, 8), true));
    let rule = Rule::gates(vec![1]);
    table.place(vec![at(PartKind::SorterExit, 12, 8, Dir::West).mirrored(true)]);
    assert_eq!(plan(&table, (6, 4), (24, 11)), None, "an exit without a rule may go");
    table.place(vec![at(PartKind::SorterExit, 12, 8, Dir::West).mirrored(true).with_rule(rule)]);
    assert_eq!(plan(&table, (6, 4), (24, 11)), Some(CommandError::CutsExit));
}

/// What the player need not tell the game.
#[test]
fn a_new_diverter_knows_who_leaves_behind_it() {
    let mut table = Table::new(bare());
    table.belts(BELT, &[(1, 5), (16, 5), (16, 1)]);
    table.belts(BELT, &[(8, 4), (8, 1)]);
    let fork = vec![at(PartKind::Diverter, 8, 5, Dir::East).mirrored(true)];
    let rule = |place: Vec<PartSpec>| place[0].rule().expect("it has one").condition.clone();
    let flights = table.world.with_rules(&[], fork.clone(), false);
    assert_eq!(rule(flights), Rule::flights(vec![0]).condition);
    let gates = table.world.with_rules(&[], fork.clone(), true);
    assert_eq!(rule(gates), Rule::gates(vec![0]).condition);
    // Nobody can know it as long as the side leads nowhere, and what was chosen stays.
    let blind = vec![at(PartKind::Diverter, 12, 5, Dir::East).mirrored(true)];
    let told = table.world.with_rules(&[], blind, true);
    assert!(told[0].rule().is_none_or(|rule| rule.condition == Condition::None));
    let chosen = vec![fork[0].clone().with_rule(Rule::gates(vec![4]))];
    assert_eq!(table.world.with_rules(&[], chosen.clone(), true), chosen);
}

/// The side belt that comes later tells the diverter that waited for it.
#[test]
fn a_belt_to_a_gate_gives_an_old_diverter_its_rule() {
    let mut table = Table::new(bare());
    table.belts(BELT, &[(1, 5), (16, 5), (16, 1)]);
    let start = drag(&table.world, &[(8, 5), (8, 1)]);
    let place = table.world.with_rules(&[], start.place, false);
    table.world.apply(Command::Edit { remove: vec![], place }).unwrap();
    let fork = spec(&table, 8, 5);
    assert_eq!(fork.rule().unwrap().condition, Rule::flights(vec![0]).condition);
    let day = table.world.check(&Command::OpenDay);
    assert_eq!(day, Ok(()));
}

/// A belt that ended there had no way on to keep, so the two join.
#[test]
fn a_line_over_the_end_of_another_joins_it() {
    let mut table = Table::new(bare());
    table.belts(BELT, &[(8, 9), (8, 5)]);
    let over = drag(&table.world, &[(4, 5), (12, 5)]);
    build(&mut table, over);
    assert_eq!((spec(&table, 8, 5).kind, spec(&table, 8, 5).dir), (BELT, Dir::East));
    // One that goes on is crossed.
    table.belts(BELT, &[(10, 9), (10, 6)]);
    table.belts(BELT, &[(14, 9), (14, 2)]);
    let over = drag(&table.world, &[(12, 5), (18, 5)]);
    build(&mut table, over);
    assert_eq!(spec(&table, 14, 5).kind, PartKind::Crossing);
}

#[test]
fn a_belt_drawn_a_field_too_far_ends_on_the_other() {
    let mut table = Table::new(bare());
    table.belts(BELT, &[(8, 9), (8, 2)]);
    let far = drag(&table.world, &[(4, 5), (9, 5)]);
    build(&mut table, far);
    assert_eq!(spec(&table, 8, 5).kind, BELT);
    assert!(table.world.layout.at(Cell::new(9, 5)).is_none());
}

#[test]
fn a_better_belt_keeps_the_way_and_the_machines_on_it() {
    let mut table = Table::new(bare());
    table.belts(BELT, &[(1, 9), (8, 9), (8, 2)]);
    table.place(vec![at(PartKind::Reader, 4, 9, Dir::East)]);
    let fast = |samples: &[(i16, i16)], world: &World| {
        let samples: Vec<Cell> = samples.iter().map(|(x, y)| Cell::new(*x, *y)).collect();
        let path = planner::trace(&world.layout, &samples, false);
        planner::drag(&world.layout, PartKind::FastBelt, &path, Dir::North, None)
    };
    let corner = fast(&[(8, 9)], &table.world);
    assert_eq!(corner.place.len(), 14, "the whole stretch, without the reader");
    build(&mut table, corner);
    assert_eq!(spec(&table, 4, 9).kind, PartKind::Reader);
    assert_eq!(spec(&table, 2, 9).dir, Dir::East);
    assert_eq!((spec(&table, 8, 9).kind, spec(&table, 8, 9).dir), (PartKind::FastBelt, Dir::North));
    // Against the bags and over the reader, with a belt of the same kind: a new motor for each.
    let back = fast(&[(6, 9), (2, 9)], &table.world);
    assert_eq!((back.stop, back.problem, back.place.len()), (None, None, 4));
    assert!(back.place.iter().all(|part| part.dir == Dir::East));
}

/// Around a tape in one drag: every field lies where the hand was, and each belt leads to the next one.
#[test]
fn a_belt_lies_where_it_was_drawn() {
    let world = World::new(bare().into(), 1);
    for shape in [
        vec![(4, 4), (4, 6), (12, 6), (12, 4)],
        vec![(4, 4), (4, 5), (12, 5), (12, 4)],
        vec![(4, 8), (9, 8), (9, 7), (4, 7), (4, 6), (9, 6)],
        vec![(4, 4), (8, 4), (8, 5), (9, 5), (9, 9)],
    ] {
        let place = drag(&world, &shape).place;
        let samples: Vec<Cell> = shape.iter().map(|(x, y)| Cell::new(*x, *y)).collect();
        let mut drawn = vec![samples[0]];
        for corner in &samples[1..] {
            while drawn[drawn.len() - 1] != *corner {
                let at = drawn[drawn.len() - 1];
                let dir = match ((corner.x - at.x).signum(), (corner.y - at.y).signum()) {
                    (1, _) => Dir::East,
                    (-1, _) => Dir::West,
                    (_, 1) => Dir::South,
                    _ => Dir::North,
                };
                drawn.push(at.step(dir));
            }
        }
        let cells: Vec<Cell> = place.iter().map(|spec| spec.cell).collect();
        assert_eq!(cells, drawn);
        let leads_on = place.windows(2).all(|pair| pair[0].cell.step(pair[0].dir) == pair[1].cell);
        assert!(leads_on, "{shape:?}");
    }
}

/// The end of a belt that happens to touch another one is no place for a diverter: the same belt goes on.
#[test]
fn a_belt_is_drawn_on_from_where_it_ended() {
    let mut table = Table::new(bare());
    table.belts(BELT, &[(4, 9), (16, 9)]);
    table.belts(BELT, &[(4, 5), (10, 5), (10, 8)]);
    let path = [Cell::new(10, 8), Cell::new(11, 8), Cell::new(12, 8)];
    let layout = &table.world.layout;
    let first = |last| planner::drag(layout, BELT, &path, Dir::East, last).place[0].clone();
    assert_eq!(first(None).kind, PartKind::Diverter, "from any other belt it branches off");
    let on = first(Some(path[0]));
    assert_eq!((on.kind, on.dir), (BELT, Dir::East));
}

#[test]
fn a_belt_that_ends_beside_a_door_leads_into_it() {
    let world = World::new(bare().into(), 1);
    let gate = world.content.airport.stands[0].cell;
    let below = gate.step(Dir::South);
    let from = (below.x - 5, below.y);
    let place = drag(&world, &[from, (below.x, below.y)]).place;
    assert_eq!(place.last().map(|spec| (spec.cell, spec.dir)), Some((below, Dir::North)));
}

#[test]
fn a_machine_looks_to_the_belt_it_touches() {
    let mut table = Table::new(bare());
    table.belts(BELT, &[(4, 5), (8, 5)]);
    let layout = &table.world.layout;
    let scanner = |x, y, dir| planner::facing(layout, at(PartKind::Scanner, x, y, dir)).dir;
    assert_eq!(scanner(9, 5, Dir::South), Dir::East);
    assert_eq!(scanner(9, 5, Dir::East), Dir::East);
    assert_eq!(scanner(9, 10, Dir::South), Dir::South, "nothing is near");
}
