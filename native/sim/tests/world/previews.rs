//! A rule can be tried on the bags that came by before it is chosen.

use crate::table::{Table, at, bare};
use sim::Command;
use sim::grid::{Cell, Dir};
use sim::part::{Config, PartKind};
use sim::preview::MEMORY;
use sim::rule::{Rule, Status};

const FORK: Cell = Cell { x: 8, y: 5 };

fn fork(rule: Rule) -> Table {
    let mut table = Table::new(bare());
    table.belts(PartKind::Belt, &[(1, 5), (16, 5), (16, 1)]);
    table.belts(PartKind::Belt, &[(8, 4), (8, 1)]);
    let spec = at(PartKind::Diverter, FORK.x, FORK.y, Dir::East).mirrored(true).with_rule(rule);
    let reader = at(PartKind::Reader, 3, 5, Dir::East);
    table.place(vec![reader, spec]);
    table
}

#[test]
fn a_rule_is_tried_on_the_bags_that_came_by() {
    let mut table = fork(Rule::flights(vec![0]));
    assert!(table.world.preview(FORK, &Rule::flights(vec![0])).bags.is_empty(), "nobody yet");
    table.world.apply(Command::OpenDay).expect("it opens");
    for _ in 0..20 * 200 {
        table.world.step();
    }
    let kept = table.world.preview(FORK, &Rule::flights(vec![0]));
    assert!(!kept.bags.is_empty() && kept.bags.len() <= MEMORY);
    for (bag, leaves) in &kept.bags {
        assert_eq!(*leaves, bag.flight == 0);
    }
    let other = table.world.preview(FORK, &Rule { except: true, ..Rule::flights(vec![0]) });
    for (one, other) in kept.bags.iter().zip(&other.bags) {
        assert_eq!((one.0, one.1), (other.0, !other.1));
    }
    let blank = table.world.preview(FORK, &Rule::default());
    assert!(blank.bags.iter().all(|(_, leaves)| !leaves));
}

/// At night nothing moves, but the board already says who comes.
#[test]
fn a_rule_about_flights_counts_the_bags_of_the_day() {
    let table = fork(Rule::default());
    assert_eq!(table.world.preview(FORK, &Rule::flights(vec![0])).day, Some((26, 50)));
    assert_eq!(table.world.preview(FORK, &Rule::flights(vec![0, 1])).day, Some((50, 50)));
    assert_eq!(table.world.preview(FORK, &Rule::status(Status::Late)).day, None);
    assert_eq!(table.world.preview(FORK, &Rule::default()).day, None);
}

#[test]
fn a_part_that_is_gone_is_forgotten_and_a_new_rule_forgets_nothing() {
    let mut table = fork(Rule::flights(vec![0]));
    table.world.apply(Command::OpenDay).expect("it opens");
    for _ in 0..20 * 200 {
        table.world.step();
    }
    let rule = Rule::flights(vec![1]);
    let before = table.world.preview(FORK, &rule).bags.len();
    let config = Config::Rule(rule.clone());
    table.world.apply(Command::Configure { cell: FORK, config }).expect("it may");
    assert_eq!(table.world.preview(FORK, &rule).bags.len(), before);
    table.world.apply(Command::Edit { remove: vec![FORK], place: vec![] }).expect("it may");
    assert!(table.world.preview(FORK, &rule).bags.is_empty());
}
