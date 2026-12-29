//! Wishes: a small machine that does what an airline would like to see, one that does not, and
//! what is said about the first bag that went the other way.

use std::collections::BTreeMap;
use std::sync::Arc;

use sim::bag::BagKind;
use sim::content::Content;
use sim::grid::{Area, Cell, Dir, UPSTAIRS};
use sim::part::PartKind::{
    Belt, Diverter, ExpressBelt, FastBelt, Reader, SorterExit, Spiral, Splitter, Store,
};
use sim::part::{Config, PartKind, PartSpec};
use sim::rule::{Condition, Rule, Status};
use sim::wish::{Breach, Outcome, Slip, Wish, WishReport};
use sim::world::World;
use sim::{Command, planner};

use crate::care::only;
use crate::table::{Table, at, bare, flight, to_flight};

/// PH alone, from its hall in row 5 to its gate at column 8.
pub fn wished(wish: Wish) -> Content {
    let mut content = only(BagKind::Trolley, 12);
    content.airport.contracts[0].wish = Some(wish);
    content
}

/// All bags of PH come early and wait for a gate that opens late.
pub fn early(content: &mut Content) {
    let ph = flight(content, "PH");
    (ph.checkin, ph.open, ph.close) = ((1, 20), 80, 130);
}

/// Mistakes in the wishes and windows. The rest of a bare airport is no airport at all.
fn mistakes(content: &Content) -> Vec<String> {
    let is_mine = |problem: &String| problem.starts_with("wish") || problem.contains("window");
    content.check().into_iter().filter(is_mine).collect()
}

fn run(table: &mut Table) -> WishReport {
    assert_eq!(mistakes(&table.world.content), Vec::<String>::new());
    table.open();
    table.run_day();
    table.world.report().unwrap().contracts[0].wish.expect("somebody has a wish")
}

pub fn direct(kind: PartKind) -> impl Fn(&mut Table) {
    move |table| table.belts(kind, &[(1, 5), (8, 5), (8, 1)])
}

/// A rack in front of the gate, for bags that were read.
pub fn with_rack(table: &mut Table) {
    table.belts(Belt, &[(1, 5), (1, 9), (8, 9), (8, 7)]);
    table.place(vec![at(Store, 8, 6, Dir::North), at(Reader, 4, 9, Dir::East)]);
    table.place(vec![at(Belt, 8, 1, Dir::North)]);
}

/// What came of it, and what is said about the first bag that did not do it.
pub fn judge(content: Content, build: impl Fn(&mut Table)) -> (Outcome, Option<(Slip, Cell, u32)>) {
    let mut table = Table::new(content);
    build(&mut table);
    let report = run(&mut table);
    let slip = |breach: Breach| (breach.slip, breach.cell, breach.count);
    (report.outcome, report.first.map(slip))
}

pub const fn cell(x: i16, y: i16) -> Cell {
    Cell::new(x, y)
}

#[test]
fn past_the_window() {
    let mut content = wished(Wish::Window {});
    content.airport.glass = (2..8).map(|x| cell(x, 9)).collect();
    let detour = |table: &mut Table| {
        table.belts(Belt, &[(1, 5), (4, 5), (4, 9), (8, 9), (8, 1)]);
    };
    assert_eq!(judge(content.clone(), detour), (Outcome::Kept, None));
    let straight = judge(content.clone(), direct(Belt));
    assert_eq!(straight, (Outcome::Broken, Some((Slip::NoGlass, cell(8, 0), 0))));
    let beside = |table: &mut Table| {
        direct(Belt)(table);
        table.belts(Belt, &[(2, 9), (3, 9)]);
    };
    assert_eq!(judge(content, beside).1, Some((Slip::OffGlass, cell(8, 0), 0)));
}

#[test]
fn a_bag_that_has_seen_the_window_counts_while_it_is_still_below() {
    let mut content = wished(Wish::Window {});
    content.airport.glass = (2..8).map(|x| cell(x, 5)).collect();
    let mut table = Table::new(content);
    direct(ExpressBelt)(&mut table);
    table.open();
    table.run_until(|world| world.flights.list[0].next > 0);
    let kept = |table: &Table| {
        let progress = table.world.wish_progress();
        (progress[0].kept, progress[0].of)
    };
    assert_eq!(kept(&table), (0, 12));
    table.run(20);
    assert_eq!(table.world.flights.list[0].loaded, 0);
    assert_eq!(kept(&table), (1, 12));
}

#[test]
fn walking_pace() {
    let content = wished(Wish::Walk {});
    assert_eq!(judge(content.clone(), direct(Belt)), (Outcome::Kept, None));
    let hurry = |table: &mut Table| {
        direct(Belt)(table);
        table
            .world
            .apply(Command::Edit {
                remove: vec![cell(5, 5)],
                place: vec![at(FastBelt, 5, 5, Dir::East)],
            })
            .unwrap();
    };
    assert_eq!(judge(content, hurry), (Outcome::Broken, Some((Slip::Ran, cell(5, 5), 0))));
}

#[test]
fn a_belt_that_is_made_faster_under_a_bag_is_no_walk() {
    let mut table = Table::new(wished(Wish::Walk {}));
    direct(Belt)(&mut table);
    table.open();
    table.run_until(|world| !world.bags.is_empty());
    table.run(40);
    let (remove, place) =
        (vec![], vec![at(FastBelt, 3, 5, Dir::East), at(FastBelt, 4, 5, Dir::East)]);
    table.world.apply(Command::Edit { remove, place }).unwrap();
    let first = table.world.wish_progress()[0].first.expect("somebody stands on it");
    assert_eq!(
        (first.slip, first.cell, first.at),
        (Slip::Ran, cell(3, 5), table.world.flights.now)
    );
}

#[test]
fn all_or_nobody() {
    let mut content = wished(Wish::Together { percent: 90, seconds: 30 });
    early(&mut content);
    assert_eq!(judge(content.clone(), with_rack), (Outcome::Kept, None));
    // As they come, over 52 seconds.
    let (outcome, first) = judge(wished(Wish::Together { percent: 90, seconds: 15 }), direct(Belt));
    let (slip, place, count) = first.unwrap();
    assert_eq!((outcome, slip, place), (Outcome::Broken, Slip::Scattered, cell(8, 0)));
    assert!((5..36).contains(&count), "{count} bags");
}

/// Two planes of one airline that leave at different hours: each of them is all or nobody.
#[test]
fn all_or_nobody_is_said_of_a_plane() {
    let mut content = two_airlines(Wish::Together { percent: 90, seconds: 30 });
    content.airport.contracts.truncate(1);
    content.airport.contracts[0].flights.push("GG".into());
    content.airport.signed.truncate(1);
    early(&mut content);
    flight(&mut content, "PH").bags = 12;
    let gg = flight(&mut content, "GG");
    (gg.source, gg.checkin, gg.open, gg.close) = (1, (1, 20), 130, 180);
    gg.bags = 12;
    let build = |table: &mut Table| {
        with_rack(table);
        table.belts(Belt, &[(1, 12), (16, 12), (16, 7)]);
        table.place(vec![at(Store, 16, 6, Dir::North), at(Reader, 4, 12, Dir::East)]);
        table.place(vec![at(Belt, 16, 1, Dir::North)]);
    };
    assert_eq!(judge(content, build), (Outcome::Kept, None));
}

#[test]
fn a_nap() {
    let nap = |open: u32| {
        let mut content = only(BagKind::PetCrate, 5);
        content.airport.contracts[0].wish = Some(Wish::Nap { bag: BagKind::PetCrate, seconds: 40 });
        content.airport.warm = vec![Area { x: 6, y: 1, w: 5, h: 8 }];
        let ph = flight(&mut content, "PH");
        (ph.checkin, ph.open, ph.close) = ((1, 10), open, open + 50);
        content
    };
    assert_eq!(judge(nap(90), with_rack), (Outcome::Kept, None));
    let (outcome, first) = judge(nap(45), with_rack);
    let (slip, place, count) = first.unwrap();
    assert_eq!((outcome, slip), (Outcome::Broken, Slip::ShortNap));
    assert!(place.x == 8 && (10..40).contains(&count), "{place:?} {count}");
    assert_eq!(judge(nap(20), direct(Belt)).1.unwrap().0, Slip::NoNap);
    // A tower is warm inside, wherever it stands.
    let mut content = nap(90);
    content.airport.warm = vec![Area { x: 20, y: 11, w: 1, h: 1 }];
    let tower = |table: &mut Table| {
        table.belts(Belt, &[(1, 5), (2, 5), (2, 8), (8, 8), (8, 1)]);
        table.place(vec![at(Reader, 2, 6, Dir::South), at(PartKind::Tower, 3, 8, Dir::East)]);
    };
    assert_eq!(judge(content, tower), (Outcome::Kept, None));
}

#[test]
fn from_desk_to_wing() {
    let mut content = wished(Wish::Prompt { seconds: 25 });
    flight(&mut content, "PH").open = 1;
    assert_eq!(judge(content.clone(), direct(Belt)), (Outcome::Kept, None));
    // Nothing holds them up. It is only far.
    let around = |table: &mut Table| {
        table.belts(Belt, &[(1, 5), (1, 14), (30, 14), (30, 8), (8, 8), (8, 1)]);
    };
    let (_, first) = judge(content.clone(), around);
    assert_eq!(first.unwrap().0, Slip::LongWay);
    // The rack keeps them for a gate that opens later.
    early(&mut content);
    let (_, first) = judge(content, with_rack);
    let (slip, place, _) = first.unwrap();
    assert_eq!((slip, place.x), (Slip::HeldUp, 8));
}

#[test]
fn kid_gloves() {
    let content = wished(Wish::KidGloves { pushes: 1 });
    let ph = to_flight(&content, "PH");
    let pushed = |times: i16| {
        let ph = ph.clone();
        move |table: &mut Table| {
            // Each arm sends them one row further down.
            table.belts(Belt, &[(1, 5), (2, 5)]);
            table.place(vec![at(Reader, 3, 5, Dir::East)]);
            table.place(vec![at(Diverter, 4, 5, Dir::East).with_rule(ph.clone())]);
            if times == 1 {
                table.belts(Belt, &[(4, 6), (4, 8), (8, 8), (8, 1)]);
                return;
            }
            table.belts(Belt, &[(4, 6), (4, 7)]);
            table.place(vec![at(Diverter, 4, 8, Dir::South).mirrored(true).with_rule(ph.clone())]);
            table.belts(Belt, &[(5, 8), (8, 8), (8, 1)]);
        }
    };
    assert_eq!(judge(content.clone(), pushed(1)), (Outcome::Kept, None));
    let twice = judge(content, pushed(2));
    assert_eq!(twice, (Outcome::Broken, Some((Slip::PushedAgain, cell(4, 8), 0))));
    let never = judge(wished(Wish::KidGloves { pushes: 0 }), pushed(1));
    assert_eq!(never, (Outcome::Broken, Some((Slip::PushedAgain, cell(4, 5), 0))));
}

#[test]
fn heavy_first_and_last_in() {
    let two_kinds = |wish: Wish| {
        let mut content = wished(wish);
        flight(&mut content, "PH").mix = BTreeMap::from([(BagKind::Trolley, 1), (BagKind::Box, 1)]);
        early(&mut content);
        content
    };
    let first_in = two_kinds(Wish::FirstIn { bag: BagKind::Box, percent: 90 });
    let last_in = two_kinds(Wish::LastIn { bag: BagKind::Box, percent: 10 });
    assert_eq!(judge(first_in.clone(), with_rack).1.unwrap().0, Slip::OutOfOrder);
    // Boxes wait on a rack of their own. The belt they come out on has the right of way, or not.
    let sorted = |boxes_first: bool| {
        move |table: &mut Table| {
            table.belts(Belt, &[(1, 5), (1, 14), (2, 14)]);
            let kind = Condition::Kind { kind: BagKind::Box };
            let boxes = Rule { condition: kind, except: false, full: false };
            table.place(vec![
                at(Reader, 3, 14, Dir::East),
                at(Diverter, 8, 14, Dir::East).mirrored(true).with_rule(boxes),
            ]);
            table.belts(Belt, &[(4, 14), (7, 14)]);
            table.belts(Belt, &[(9, 14), (12, 14), (12, 13)]);
            table.belts(Belt, &[(8, 13), (8, 12)]);
            let lead = |seconds: u32, x: i16, y: i16| PartSpec {
                config: Config::Lead(seconds),
                ..at(Store, x, y, Dir::North)
            };
            // Whoever is let go half a minute earlier is there first.
            let (early, late) = if boxes_first { (30, 0) } else { (0, 30) };
            table.place(vec![lead(early, 8, 11), lead(late, 12, 12)]);
            table.belts(Belt, &[(12, 7), (12, 3), (9, 3)]);
            table.belts(Belt, &[(8, 6), (8, 1)]);
        }
    };
    assert_eq!(judge(first_in.clone(), sorted(true)), (Outcome::Kept, None));
    assert_eq!(judge(last_in.clone(), sorted(false)), (Outcome::Kept, None));
    assert_eq!(judge(first_in, sorted(false)).1.unwrap().0, Slip::OutOfOrder);
    assert_eq!(judge(last_in, sorted(true)).1.unwrap().0, Slip::NotLast);
}

#[test]
fn a_quiet_hour() {
    let content = |from: u32, to: u32| wished(Wish::Silence { from, to, percent: 10 });
    // The first bags come down after six seconds and nobody after a minute.
    assert_eq!(judge(content(1, 5), direct(Belt)), (Outcome::Kept, None));
    let (outcome, first) = judge(content(20, 40), direct(Belt));
    let (slip, place, count) = first.unwrap();
    assert_eq!((outcome, slip, place), (Outcome::Broken, Slip::Loud, cell(0, 5)));
    assert!(count > 100, "{count} percent");
}

#[test]
fn hardly_there() {
    let content = |most: u32| wished(Wish::Thrifty { most });
    let spent = |kind: PartKind| {
        let mut table = Table::new(content(0));
        direct(kind)(&mut table);
        run(&mut table).kept
    };
    let (slow, fast) = (spent(Belt), spent(ExpressBelt));
    assert!(slow > 0 && fast > slow, "{slow} and {fast} for each bag");
    // Nobody else is on these belts, so it is what the report says for the whole day.
    let mut table = Table::new(content(slow));
    direct(Belt)(&mut table);
    assert_eq!(run(&mut table).outcome, Outcome::Kept);
    let energy = table.world.report().unwrap().energy;
    assert!(energy.abs_diff(slow) * 20 <= energy, "{slow} instead of {energy}");
    let (outcome, first) = judge(content(slow), direct(ExpressBelt));
    assert_eq!(outcome, Outcome::Broken);
    assert_eq!(first, Some((Slip::Hungry, cell(0, 5), fast)));
}

#[test]
fn not_on_the_grass() {
    let content = wished(Wish::OffLimits { strip: Area { x: 4, y: 3, w: 2, h: 10 } });
    let around = |table: &mut Table| table.belts(Belt, &[(1, 5), (1, 14), (8, 14), (8, 1)]);
    assert_eq!(judge(content.clone(), around), (Outcome::Kept, None));
    let across = judge(content.clone(), direct(Belt));
    assert_eq!(across, (Outcome::Broken, Some((Slip::BuiltOver, cell(4, 5), 0))));
    // Taking it away at night is early enough, during the day it is not.
    let mut table = Table::new(content);
    around(&mut table);
    let stray = || vec![at(Belt, 5, 7, Dir::East)];
    table.place(stray());
    table.world.apply(Command::Edit { remove: vec![cell(5, 7)], place: vec![] }).unwrap();
    table.open();
    table.run(20);
    assert_eq!(table.world.wish_progress()[0].first, None);
    table.place(stray());
    table.run(1);
    assert_eq!(table.world.wish_progress()[0].first.unwrap().slip, Slip::BuiltOver);
}

#[test]
fn never_all_of_them() {
    let content = wished(Wish::Spread { percent: 60 });
    let one_way = |table: &mut Table| {
        table.belts(Belt, &[(1, 5), (8, 5), (8, 1)]);
        table
            .world
            .apply(Command::Edit {
                remove: vec![cell(2, 5), cell(4, 5), cell(6, 5)],
                place: vec![2, 4, 6].into_iter().map(|x| at(Reader, x, 5, Dir::East)).collect(),
            })
            .unwrap();
    };
    let (outcome, first) = judge(content.clone(), one_way);
    let (slip, place, count) = first.unwrap();
    assert_eq!((outcome, slip, place), (Outcome::Broken, Slip::Crowded, cell(4, 5)));
    assert!((61..=70).contains(&count), "{count}");
    let two_ways = |table: &mut Table| {
        table.belts(Belt, &[(1, 5), (3, 5)]);
        table.place(vec![at(Splitter, 4, 5, Dir::East)]);
        table.belts(Belt, &[(5, 5), (8, 5), (8, 1)]);
        table.belts(Belt, &[(4, 4), (4, 3), (7, 3)]);
    };
    assert_eq!(judge(content, two_ways), (Outcome::Kept, None));
}

#[test]
fn upstairs_until_it_is_time() {
    let mut content = wished(Wish::Upstairs {});
    early(&mut content);
    let airport = &mut content.airport;
    airport.floors = 2;
    let mut upper = airport.parcels[0].clone();
    upper.area = Area { y: UPSTAIRS, ..upper.area };
    airport.parcels.push(upper);
    airport.sources[0].cell.y += UPSTAIRS;
    let row = UPSTAIRS + 5;
    let at_once = |table: &mut Table| {
        table.belts(Belt, &[(1, row), (3, row)]);
        table.place(vec![at(Spiral, 4, row, Dir::East)]);
        let (long, _) = Spiral.size();
        table.belts(Belt, &[(4 + long, 5), (8, 5), (8, 1)]);
    };
    let (outcome, first) = judge(content.clone(), at_once);
    let (slip, place, count) = first.unwrap();
    assert_eq!((outcome, slip, place), (Outcome::Broken, Slip::DownEarly, cell(4, row)));
    assert!((60..80).contains(&count), "{count} s too early");
    let waits = |table: &mut Table| {
        table.belts(Belt, &[(1, row), (1, row + 5), (2, row + 5)]);
        table.place(vec![
            at(Reader, 3, row + 5, Dir::East),
            at(Store, 4, row + 5, Dir::East),
            at(Spiral, 9, row + 5, Dir::East),
        ]);
        let (long, _) = Spiral.size();
        table.belts(Belt, &[(9 + long, 10), (12, 10), (12, 3), (8, 3), (8, 1)]);
    };
    assert_eq!(judge(content, waits), (Outcome::Kept, None));
}

/// PH and GG with a contract each, and PH wants something.
fn two_airlines(wish: Wish) -> Content {
    let mut content = bare();
    content.airport.flights.truncate(2);
    let mut contracts = content.airport.contracts.clone();
    contracts.truncate(1);
    let mut other = contracts[0].clone();
    (contracts[0].flights, contracts[0].wish) = (vec!["PH".into()], Some(wish));
    (other.id, other.flights) = ("other".into(), vec!["GG".into()]);
    contracts.push(other);
    content.airport.contracts = contracts;
    content.airport.signed.push("other".into());
    content.airport.goal = 1;
    content
}

#[test]
fn not_with_them() {
    let content = two_airlines(Wish::Apart { contract: "other".into() });
    let gg = to_flight(&content, "GG");
    // Both come out of one hall: the belt between the reader and the first arm has to carry them both.
    let one_belt = |table: &mut Table, reads_twice: bool| {
        table.belts(Belt, &[(1, 5), (2, 5)]);
        table.place(vec![
            at(Reader, 3, 5, Dir::East),
            at(Diverter, 8, 5, Dir::East)
                .mirrored(true)
                .with_rule(Rule { except: true, ..gg.clone() }),
        ]);
        table.belts(Belt, &[(4, 5), (5, 5)]);
        let next = if reads_twice { Reader } else { Belt };
        table.place(vec![at(next, 6, 5, Dir::East), at(Belt, 7, 5, Dir::East)]);
        table.belts(Belt, &[(8, 4), (8, 1)]);
        table.belts(Belt, &[(9, 5), (16, 5), (16, 1)]);
    };
    assert_eq!(judge(content.clone(), |table| one_belt(table, false)), (Outcome::Kept, None));
    let (outcome, first) = judge(content.clone(), |table| one_belt(table, true));
    assert_eq!((outcome, first.unwrap().0), (Outcome::Broken, Slip::Shared));
    let mut apart = content;
    flight(&mut apart, "GG").source = 1;
    let two_belts = |table: &mut Table| {
        direct(Belt)(table);
        table.belts(Belt, &[(1, 12), (16, 12), (16, 1)]);
    };
    assert_eq!(judge(apart.clone(), two_belts), (Outcome::Kept, None));
    // Two planes of one airline that are not on speaking terms.
    let own = apart.airport.contracts[0].id.clone();
    apart.airport.contracts.truncate(1);
    apart.airport.signed.truncate(1);
    apart.airport.contracts[0].flights.push("GG".into());
    apart.airport.contracts[0].wish = Some(Wish::Apart { contract: own });
    assert_eq!(mistakes(&apart), Vec::<String>::new());
    assert_eq!(judge(apart, two_belts), (Outcome::Kept, None));
}

#[test]
fn nobody_sees_them() {
    let mut content = wished(Wish::Unseen {});
    content.airport.glass = (2..8).map(|x| cell(x, 5)).collect();
    let (outcome, first) = judge(content.clone(), direct(Belt));
    let first = first.map(|(slip, cell, _)| (slip, cell));
    assert_eq!((outcome, first), (Outcome::Broken, Some((Slip::Seen, cell(2, 5)))));
    let around = |table: &mut Table| {
        table.belts(Belt, &[(1, 5), (1, 7), (9, 7), (9, 3), (8, 3), (8, 1)]);
    };
    assert_eq!(judge(content.clone(), around), (Outcome::Kept, None));
    content.airport.glass.clear();
    assert_eq!(mistakes(&content).len(), 1);
}

#[test]
fn not_all_at_once() {
    let bags = |bags: u32| wished(Wish::Trickle { bags });
    let (outcome, first) = judge(bags(1), direct(Belt));
    let (slip, _, count) = first.expect("two of them meet");
    assert_eq!((outcome, slip, count), (Outcome::Broken, Slip::TooMany, 2));
    let all = to_all(&bags(1));
    assert_eq!(judge(bags(all - 1), direct(Belt)), (Outcome::Kept, None));
    assert_eq!(mistakes(&bags(all)).len(), 1, "everybody may come: that is no wish");
}

/// Bags of the plane that has the wish.
fn to_all(content: &Content) -> u32 {
    let code = &content.airport.contracts[0].flights[0];
    content.airport.flights.iter().find(|flight| flight.code == *code).unwrap().bags
}

#[test]
fn ahead_of_them() {
    let mut content = two_airlines(Wish::Before { contract: "other".into(), percent: 90 });
    flight(&mut content, "GG").source = 1;
    let first = &content.airport.flights[0];
    let (checkin, open, close) = (first.checkin, first.open, first.close);
    let two_belts = |table: &mut Table| {
        direct(Belt)(table);
        table.belts(Belt, &[(1, 12), (5, 12), (5, 7), (16, 7), (16, 1)]);
    };
    let mut together = content.clone();
    let other = flight(&mut together, "GG");
    (other.checkin, other.open, other.close) = (checkin, open, close);
    let (outcome, first) = judge(together, two_belts);
    assert_eq!((outcome, first.unwrap().0), (Outcome::Broken, Slip::Overtaken));
    let other = flight(&mut content, "GG");
    (other.open, other.close) = (close + 1, close + 60);
    assert_eq!(judge(content.clone(), two_belts), (Outcome::Kept, None));
    let own = content.airport.contracts[0].id.clone();
    content.airport.contracts[0].wish = Some(Wish::Before { contract: own, percent: 90 });
    assert_eq!(mistakes(&content).len(), 1);
}

#[test]
fn neck_and_neck() {
    let mut content = two_airlines(Wish::NeckAndNeck { percent: 95, seconds: 10 });
    content.airport.contracts.truncate(1);
    content.airport.contracts[0].flights.push("GG".into());
    content.airport.signed.truncate(1);
    let gg = flight(&mut content, "GG");
    gg.source = 1;
    (gg.checkin, gg.open, gg.close) = ((6, 58), 20, 84);
    let build = |table: &mut Table| {
        direct(Belt)(table);
        table.belts(Belt, &[(1, 12), (5, 12), (5, 7), (16, 7), (16, 1)]);
    };
    assert_eq!(judge(content.clone(), build), (Outcome::Kept, None));
    let gg = flight(&mut content, "GG");
    (gg.checkin, gg.open, gg.close) = ((26, 78), 40, 104);
    let (outcome, first) = judge(content, build);
    let (slip, place, count) = first.unwrap();
    assert_eq!((outcome, slip, place), (Outcome::Broken, Slip::Behind, cell(16, 0)));
    assert!((11..40).contains(&count), "{count} s behind");
}

/// A loop beside the gate. Its exit for PH lets a bag go that has so much time left.
fn with_loop(rule: Rule) -> impl Fn(&mut Table) {
    move |table| {
        table.belts(Belt, &[(1, 5), (1, 12), (2, 12)]);
        table.place(vec![at(Reader, 3, 12, Dir::East)]);
        table.place(vec![at(Belt, 4, 12, Dir::East)]);
        table.place(planner::ring(cell(5, 8), cell(11, 14), true));
        table
            .world
            .apply(Command::Edit {
                remove: vec![cell(8, 8)],
                place: vec![at(SorterExit, 8, 8, Dir::East).mirrored(true).with_rule(rule.clone())],
            })
            .unwrap();
        table.belts(Belt, &[(8, 7), (8, 1)]);
    }
}

#[test]
fn a_lap_of_honour() {
    let mut content = wished(Wish::Lap {});
    early(&mut content);
    let early = Condition::Status { status: Status::Early };
    let when_open = Rule { condition: early, except: true, full: false };
    assert_eq!(judge(content.clone(), with_loop(when_open)), (Outcome::Kept, None));
    let ph = to_flight(&content, "PH");
    let at_once = judge(content.clone(), with_loop(ph));
    assert_eq!(at_once, (Outcome::Broken, Some((Slip::HalfRound, cell(5, 12), 0))));
    assert_eq!(judge(content, direct(Belt)).1, Some((Slip::NoLoop, cell(8, 0), 0)));
}

#[test]
fn never_still() {
    let mut content = wished(Wish::NeverStill { seconds: 5 });
    early(&mut content);
    let early = Condition::Status { status: Status::Early };
    let when_open = Rule { condition: early, except: true, full: false };
    assert_eq!(judge(content.clone(), with_loop(when_open)), (Outcome::Kept, None));
    let (outcome, first) = judge(content.clone(), with_rack);
    let (slip, place, count) = first.unwrap();
    assert_eq!((outcome, slip, place.x), (Outcome::Broken, Slip::Stood, 8));
    assert!(count > 30, "{count} s");
    // In front of a closed door it is the door that holds them up.
    let mut table = Table::new(content);
    direct(Belt)(&mut table);
    let first = run(&mut table).first.unwrap();
    assert!(first.spot.is_some(), "{first:?}");
}

#[test]
fn a_ride_on_the_cart() {
    let content = wished(Wish::Ride { fields: 12 });
    assert_eq!(judge(content.clone(), by_cart), (Outcome::Kept, None));
    assert_eq!(judge(content, direct(Belt)).1, Some((Slip::NoCart, cell(8, 0), 0)));
    let longer = wished(Wish::Ride { fields: 13 });
    assert_eq!(judge(longer, by_cart).1, Some((Slip::ShortRide, cell(8, 0), 12)));
}

/// PH on a cart, at the desk every second or so. Whoever gets on waits for two seconds.
fn by_cart(table: &mut Table) {
    table.belts(Belt, &[(1, 5), (1, 9), (2, 9)]);
    table.place(planner::cart(cell(3, 9), cell(15, 9), 0));
    table.belts(Belt, &[(17, 9), (18, 9), (18, 3), (8, 3), (8, 1)]);
}

#[test]
fn one_road_at_a_time() {
    let hops = |fields| wished(Wish::ShortHops { fields });
    assert_eq!(judge(hops(12), by_cart), (Outcome::Kept, None));
    assert_eq!(judge(hops(11), direct(Belt)), (Outcome::Kept, None), "nobody has to ride");
    let (outcome, first) = judge(hops(11), by_cart);
    assert_eq!((outcome, first), (Outcome::Broken, Some((Slip::LongRide, cell(3, 9), 12))));
    assert_eq!(mistakes(&hops(1)).len(), 1, "a station is two fields long");
}

#[test]
fn a_cart_of_our_own() {
    let content = wished(Wish::OwnCart {});
    assert_eq!(judge(content.clone(), by_cart), (Outcome::Kept, None));
    assert_eq!(judge(content, direct(Belt)).1, Some((Slip::NoCart, cell(8, 0), 0)));
    // Somebody else checks in at the same hall and gets on.
    let mut shared = bare();
    let ph = flight(&mut shared, "PH").clone();
    let gg = flight(&mut shared, "GG");
    (gg.source, gg.stand, gg.checkin) = (ph.source, 1, ph.checkin);
    (gg.open, gg.close) = (ph.open, ph.close);
    shared.airport.contracts[0].wish = Some(Wish::OwnCart {});
    let gg = to_flight(&shared, "GG");
    let (_, first) = judge(shared, |table| {
        by_cart(table);
        table.place(vec![
            at(Reader, 18, 6, Dir::North),
            at(Diverter, 16, 3, Dir::West).mirrored(true).with_rule(gg.clone()),
            at(Belt, 16, 2, Dir::North),
            at(Belt, 16, 1, Dir::North),
        ]);
    });
    assert_eq!(first.map(|(slip, place, _)| (slip, place)), Some((Slip::Company, cell(3, 9))));
}

#[test]
fn left_and_right() {
    let mut content = wished(Wish::Pairs { bags: [BagKind::Trolley, BagKind::Box], percent: 5 });
    let ph = flight(&mut content, "PH");
    (ph.mix, ph.bags) = (BTreeMap::from([(BagKind::Trolley, 1), (BagKind::Box, 1)]), 30);
    early(&mut content);
    let (outcome, first) = judge(content.clone(), with_rack);
    let (slip, place, count) = first.unwrap();
    assert_eq!((outcome, slip, place), (Outcome::Broken, Slip::OutOfTurn, cell(8, 0)));
    assert!(count > 20, "{count} percent");
    // A rack for each kind. Where the two belts meet they take turns.
    let two_racks = |table: &mut Table| {
        table.belts(Belt, &[(1, 5), (1, 14), (2, 14)]);
        let boxes = Condition::Kind { kind: BagKind::Box };
        let boxes = Rule { condition: boxes, except: false, full: false };
        table.place(vec![
            at(Reader, 3, 14, Dir::East),
            at(Diverter, 6, 14, Dir::East).mirrored(true).with_rule(boxes),
        ]);
        table.belts(Belt, &[(4, 14), (5, 14)]);
        table.belts(Belt, &[(7, 14), (10, 14), (10, 13)]);
        table.place(vec![at(Belt, 6, 13, Dir::North)]);
        table.place(vec![at(Store, 6, 12, Dir::North), at(Store, 10, 12, Dir::North)]);
        table.place(vec![at(Store, 6, 7, Dir::North), at(Store, 10, 7, Dir::North)]);
        table.belts(Belt, &[(6, 2), (7, 2)]);
        table.belts(Belt, &[(10, 2), (9, 2)]);
        table.belts(Belt, &[(8, 2), (8, 1)]);
    };
    let (outcome, first) = judge(content, two_racks);
    assert_eq!(outcome, Outcome::Kept, "{first:?}");
}

#[test]
fn the_percent_comes_first() {
    let mut table = Table::new(wished(Wish::Walk {}));
    let report = run(&mut table);
    assert_eq!((report.outcome, report.kept, report.of), (Outcome::TooFew, 0, 12));
    assert!(!table.world.report().unwrap().contracts[0].met);
}

#[test]
fn a_missed_wish_costs_nothing() {
    let books = |wish: Option<Wish>| {
        let mut content = only(BagKind::Trolley, 12);
        content.airport.contracts[0].wish = wish;
        let mut table = Table::new(content);
        direct(FastBelt)(&mut table);
        table.open();
        table.run_day();
        let mut report = table.world.report().unwrap().clone();
        report.contracts[0].wish = None;
        (report, table.world.books.money, table.world.books.stamps)
    };
    assert_eq!(books(Some(Wish::Walk {})), books(None));
}

#[test]
fn a_fulfilled_wish_is_written_into_the_books_once() {
    let mut content = wished(Wish::Walk {});
    let contract = content.airport.contracts[0].id.clone();
    let thanks = r#"[{"do": "flag", "flag": "tea"}, {"do": "stamps", "count": 2}]"#;
    content.airport.contracts[0].thanks = serde_json::from_str(thanks).unwrap();
    let mut table = Table::new(content);
    direct(FastBelt)(&mut table);
    assert_eq!(run(&mut table).outcome, Outcome::Broken);
    assert!(
        table.world.books.pleased.is_empty() && !table.world.books.memory.flags.contains("tea")
    );
    let stamps = table.world.books.stamps;
    direct(Belt)(&mut table);
    for _ in 0..2 {
        assert_eq!(run(&mut table).outcome, Outcome::Kept);
        assert!(table.world.books.pleased.contains(&contract));
        assert!(table.world.books.memory.flags.contains("tea"));
        assert_eq!(table.world.books.stamps, stamps + 2, "thanks are said once");
    }
}

#[test]
fn a_save_in_the_middle_of_the_day_knows_every_record() {
    let all = [
        Wish::Window {},
        Wish::Together { percent: 90, seconds: 30 },
        Wish::Spread { percent: 60 },
        Wish::Thrifty { most: 1 },
        Wish::Silence { from: 20, to: 60, percent: 10 },
        Wish::Lap {},
        Wish::NeverStill { seconds: 5 },
    ];
    for wish in all {
        let mut content = wished(wish.clone());
        content.airport.glass = (2..8).map(|y| cell(8, y)).collect();
        early(&mut content);
        let mut table = Table::new(content);
        let is_early = Condition::Status { status: Status::Early };
        with_loop(Rule { condition: is_early, except: true, full: false })(&mut table);
        table.open();
        table.run(20 * 86);
        assert!(table.world.flights.list[0].loaded > 0 && !table.world.bags.is_empty());
        let text = table.world.to_json();
        let mut again = World::from_json(Arc::clone(&table.world.content), &text).unwrap();
        assert_eq!(again.to_json(), text, "{wish:?}");
        assert_eq!(again.wish_progress(), table.world.wish_progress());
        let end = table.world.clock + 20 * 100;
        table.world.run_until(end);
        again.run_until(end);
        assert_eq!(again.to_json(), table.world.to_json(), "{wish:?}");
        assert!(again.report().unwrap().contracts[0].wish.is_some());
    }
}

#[test]
fn a_wish_nobody_could_fulfil_is_a_mistake_in_the_data() {
    let check = |wish: Wish| {
        let mut content = wished(wish);
        content.airport.glass.clear();
        mistakes(&content).len()
    };
    assert_eq!(check(Wish::Walk {}), 0);
    let impossible = [
        Wish::Window {},
        Wish::NeckAndNeck { percent: 95, seconds: 10 },
        Wish::Nap { bag: BagKind::PetCrate, seconds: 60 },
        Wish::FirstIn { bag: BagKind::Skis, percent: 90 },
        Wish::Silence { from: 50, to: 40, percent: 10 },
        Wish::OffLimits { strip: Area { x: 7, y: 0, w: 3, h: 2 } },
        Wish::Upstairs {},
        Wish::Apart { contract: "nobody".into() },
        Wish::Pairs { bags: [BagKind::Box; 2], percent: 5 },
        Wish::KidGloves { pushes: 2 },
    ];
    for wish in impossible {
        assert!(check(wish.clone()) > 0, "{wish:?}");
    }
    let strict = |text: &str| serde_json::from_str::<Wish>(text).is_err();
    assert!(strict(r#"{"kind":"walk","seconds":3}"#));
    assert!(strict(r#"{"kind":"together"}"#));
    assert!(strict(r#"{"kind":"fly"}"#));
    assert!(!strict(r#"{"kind":"together","seconds":40}"#));
}
