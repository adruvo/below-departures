//! The hour and the power: wishes about them, hours with less of it, and bars that watch the fuse.

use std::sync::Arc;

use sim::content::Content;
use sim::event::MotionKind;
use sim::fuse::Spell;
use sim::grid::{Cell, Dir};
use sim::hold::Until;
use sim::incident::Target;
use sim::part::{Config, PartKind, PartSpec};
use sim::wish::{Outcome, Slip, Wish};
use sim::world::World;
use sim::{Command, CommandError};

use crate::table::{Table, at, bare, flight};
use crate::wishes::{cell, direct, early, judge, wished};

fn bar(x: i16, y: i16, until: Until) -> PartSpec {
    PartSpec { config: Config::Hold(until), ..at(PartKind::HoldBar, x, y, Dir::East) }
}

#[test]
fn only_candles() {
    let content = |most: u32| {
        let mut content = wished(Wish::Dim { most });
        content.airport.power = Some(5000);
        content
    };
    assert_eq!(judge(content(30), direct(PartKind::Belt)), (Outcome::Kept, None));
    let (outcome, first) = judge(content(30), direct(PartKind::ExpressBelt));
    let (slip, place, count) = first.unwrap();
    assert_eq!((outcome, slip, place), (Outcome::Broken, Slip::TooBright, cell(0, 5)));
    assert!(count > 30, "{count} at once");
}

/// PH with a bar for three on its way.
fn with_bar(table: &mut Table) {
    direct(PartKind::Belt)(table);
    table.world.apply(Command::Edit { remove: vec![cell(6, 5)], place: Vec::new() }).unwrap();
    table.place(vec![bar(6, 5, Until::Bags(3))]);
}

#[test]
fn in_teams_of_three() {
    let content = |percent: u32| {
        let mut content = wished(Wish::Teams { bags: 3, percent });
        let ph = flight(&mut content, "PH");
        (ph.checkin, ph.open, ph.close) = ((1, 8), 2, 130);
        content
    };
    assert_eq!(judge(content(75), with_bar), (Outcome::Kept, None));
    let (outcome, first) = judge(content(75), direct(PartKind::Belt));
    let (slip, _, count) = first.unwrap();
    assert_eq!((outcome, slip), (Outcome::Broken, Slip::LooseTeam));
    assert_ne!(count, 3);
}

#[test]
fn hush_under_the_telescope() {
    let content = |from: u32, to: u32| {
        let area = (2, 4, 4, 3).into();
        let mut content = wished(Wish::Hush { area, from, to });
        early(&mut content);
        content
    };
    assert_eq!(judge(content(100, 120), direct(PartKind::Belt)), (Outcome::Kept, None));
    let (outcome, first) = judge(content(8, 12), direct(PartKind::Belt));
    let (slip, place, _) = first.unwrap();
    assert_eq!((outcome, slip, place.y), (Outcome::Broken, Slip::Stirred, 5));
    // Whoever stands does not stir, and carts do not touch the floor.
    let around = |table: &mut Table| {
        table.belts(PartKind::Belt, &[(1, 5), (1, 9), (8, 9), (8, 1)]);
    };
    assert_eq!(judge(content(8, 12), around), (Outcome::Kept, None));
}

#[test]
fn lights_in_the_sky() {
    let content = |from: u32, to: u32| {
        let mut content = wished(Wish::Show { from, to });
        early(&mut content);
        content.airport.glass = (1..7).map(|y| cell(8, y)).collect();
        content
    };
    assert_eq!(judge(content(1, 100), direct(PartKind::Belt)), (Outcome::Kept, None));
    // Everybody has walked over it long before.
    let (outcome, first) = judge(content(79, 100), direct(PartKind::ExpressBelt));
    assert_eq!((outcome, first.unwrap().0), (Outcome::Broken, Slip::OffShow));
    let waiting = |table: &mut Table| {
        direct(PartKind::Belt)(table);
        table.world.apply(Command::Edit { remove: vec![cell(6, 5)], place: Vec::new() }).unwrap();
        table.place(vec![bar(6, 5, Until::Hour(80))]);
    };
    assert_eq!(judge(content(79, 125), waiting), (Outcome::Kept, None));
}

#[test]
fn a_wish_about_an_hour_nobody_has_is_a_mistake() {
    let is_wrong = |wish: Wish| {
        let mut content = wished(wish);
        content.airport.glass.clear();
        content.airport.power = None;
        content.check().iter().any(|problem| problem.starts_with("wish"))
    };
    assert!(is_wrong(Wish::Dim { most: 10 }), "power does not matter there");
    assert!(is_wrong(Wish::Teams { bags: 1, percent: 90 }));
    assert!(is_wrong(Wish::Show { from: 1, to: 60 }), "no window");
    assert!(is_wrong(Wish::Hush { area: (0, 0, 40, 40).into(), from: 1, to: 60 }));
}

/// A belt to PH in a hall with so much power.
fn with_power(limit: u32) -> Content {
    let mut content = bare();
    content.airport.power = Some(limit);
    content
}

#[test]
fn at_some_hours_there_is_less_power() {
    let mut content = with_power(1000);
    content.airport.spells = vec![Spell { from: 10, to: 20, percent: 40 }];
    let mut table = Table::new(content);
    direct(PartKind::Belt)(&mut table);
    assert_eq!(table.world.power_now(), Some(1000));
    table.open();
    table.run(15 * 20);
    assert_eq!(table.world.power_now(), Some(400));
    table.run(6 * 20);
    assert_eq!(table.world.power_now(), Some(1000));
    assert_eq!(table.world.power_limit(), Some(1000), "the works look at the whole of it");
}

#[test]
fn some_fuses_take_longer_to_change() {
    let longest = |seconds: Option<u32>| {
        let mut content = with_power(8);
        content.airport.dark_seconds = seconds;
        let mut table = Table::new(content);
        direct(PartKind::Belt)(&mut table);
        table.open();
        table.run_until(|world: &World| world.fuse.is_dark());
        table.world.fuse.dark
    };
    assert_eq!((longest(None), longest(Some(25))), (8 * 20, 25 * 20));
}

/// How often the fuse blows on a day, and how often the bar goes up.
fn with_watch(until: Option<Until>) -> (u32, usize, usize) {
    let mut table = Table::new(with_power(20));
    table.belts(PartKind::Belt, &[(1, 5), (8, 5), (8, 1)]);
    if let Some(until) = until {
        table.world.apply(Command::Edit { remove: vec![cell(3, 5)], place: Vec::new() }).unwrap();
        table.place(vec![bar(3, 5, until)]);
    }
    table.open();
    table.run_day();
    let motions = table.world.drain_motions();
    let ups = motions.iter().filter(|motion| motion.what == MotionKind::BarUp).count();
    (table.world.fuse.blown, ups, table.delivered("PH"))
}

#[test]
fn a_bar_that_watches_the_fuse_saves_it() {
    let (blown, _, _) = with_watch(None);
    assert!(blown > 0);
    let (saved, ups, arrived) = with_watch(Some(Until::Fuse(30)));
    assert_eq!(saved, 0);
    assert!(ups > 1 && arrived > 0, "{ups} times up, {arrived} bags");
}

#[test]
fn a_bar_learns_to_watch_the_fuse_on_an_evening() {
    let mut content = with_power(20);
    let setting = sim::arrival::Novelty::Setting(sim::arrival::Setting::WatchFuse);
    content.airport.arrives.insert(setting, 2);
    let table = Table::new(content);
    let edit = |until: Until| Command::Edit { remove: Vec::new(), place: vec![bar(3, 5, until)] };
    assert_eq!(table.world.check(&edit(Until::Fuse(30))), Err(CommandError::WrongConfig));
    let table = Table::new(with_power(20));
    assert!(table.world.check(&edit(Until::Fuse(30))).is_ok());
    assert!(table.world.check(&edit(Until::Fuse(100))).is_err());
}

/// One belt on the wire of somebody else for a minute: it runs on and the fuse does not feel it.
#[test]
fn an_electrician_hangs_a_belt_on_another_wire() {
    let mut content = with_power(1000);
    let shift = serde_json::json!({"seats": 1, "people": [{"id": "sigrid_aas"}]});
    content.airport.shift = Some(serde_json::from_value(shift).unwrap());
    let mut table = Table::new(content);
    direct(PartKind::Belt)(&mut table);
    table.open();
    table.run(20 * 20);
    let before = table.world.fuse.draw;
    let on = Target { cell: Some(Cell::new(4, 5)), ..Target::default() };
    let call = Command::Decide { incident: "sigrid_aas".into(), choice: "go".into(), on };
    table.world.apply(call).unwrap();
    table.run(10 * 20);
    assert!(before > 0 && table.world.fuse.draw < before, "{before}");
    let content = Arc::clone(&table.world.content);
    let mut loaded = World::from_json(content, &table.world.to_json()).unwrap();
    table.run(55 * 20);
    assert!(table.world.is_incident_over("sigrid_aas"), "after a minute it is over");
    loaded.run_until(table.world.clock);
    assert_eq!(loaded.to_json(), table.world.to_json());
}

/// The kettle of the crew: a fifth less for forty seconds, on top of what the hour brings.
#[test]
fn a_kettle_takes_its_part_of_the_power() {
    let mut content = with_power(1000);
    content.airport.spells = vec![Spell { from: 0, to: 60, percent: 50 }];
    let kettle = serde_json::json!({
        "when": {"day": 1},
        "asks": {"rings": {"at": 10, "seconds": 15}, "choices": [
            {"id": "tea", "effects": [{"do": "power", "seconds": 40, "percent": 80}]},
            {"id": "no"}
        ]}
    });
    content.airport.incidents.insert("kettle".into(), serde_json::from_value(kettle).unwrap());
    let mut table = Table::new(content);
    direct(PartKind::Belt)(&mut table);
    table.open();
    table.run(12 * 20);
    let on = Target::default();
    let call = Command::Decide { incident: "kettle".into(), choice: "tea".into(), on };
    table.world.apply(call).unwrap();
    assert_eq!(table.world.power_now(), Some(400));
    table.run(41 * 20);
    assert_eq!(table.world.power_now(), Some(500));
}
