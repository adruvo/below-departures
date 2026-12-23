//! Trouble that the board announces: what it does, and that there is an answer.

use std::sync::Arc;

use sim::cause::Cause;
use sim::command::{Command, CommandError};
use sim::content::Content;
use sim::event::{Event, Stage};
use sim::grid::Dir;
use sim::part::PartKind::{Belt, FastBelt, Reader};
use sim::tip::{Medal, Tip};
use sim::trouble::{Trouble, TroubleKind, Troubles};
use sim::world::{Time, World};

use crate::table::{Table, at, bare, flight};

fn with(kinds: &[TroubleKind]) -> Content {
    let mut content = bare();
    content.airport.troubles = Some(Troubles { from_day: 1, every: 2, kinds: kinds.to_vec() });
    content
}

/// The hall of PH leads to the gate of PH, that of GG to nowhere.
fn table_with(kind: TroubleKind) -> Table {
    let mut content = with(&[kind]);
    // No other flight that could ever come leaves room for every kind of trouble.
    content.airport.flights.truncate(2);
    let mut table = Table::new(content);
    table.belts(Belt, &[(1, 5), (8, 5), (8, 1)]);
    table.place(vec![at(Reader, 2, 5, Dir::East)]);
    table
}

fn told(table: &Table) -> Vec<(TroubleKind, Stage)> {
    let trouble = |event: &Event| match event {
        Event::Trouble { what, stage, .. } => Some((*what, *stage)),
        _ => None,
    };
    table.events.iter().filter_map(trouble).collect()
}

#[test]
fn fog_moves_later_flights_and_makes_the_day_longer() {
    let calm = Table::new(bare());
    let mut table = table_with(TroubleKind::Fog);
    let Some(Trouble::Fog { from, delay }) = table.world.trouble else { panic!("no fog") };
    for (id, flight) in table.world.flights.active() {
        let before = calm.world.flights.get(id);
        let later = if before.open >= from { delay } else { 0 };
        assert_eq!((flight.open, flight.close), (before.open + later, before.close + later));
        assert_eq!(flight.arrivals, before.arrivals);
    }
    table.open();
    table.run_day();
    assert_eq!(told(&table), [(TroubleKind::Fog, Stage::Begins)]);
    assert_eq!(table.delivered("PH"), 26);
}

#[test]
fn a_changed_gate_is_fixed_and_only_for_one_day() {
    let mut table = table_with(TroubleKind::GateChange);
    let Some(Trouble::GateChange { flight, from, to }) = table.world.trouble else {
        panic!("no gate change")
    };
    assert_ne!(from, to);
    assert_eq!(table.world.flights.get(flight).stand, to);
    let back = Command::MoveFlight { flight, stand: from };
    assert_eq!(table.world.check(&back), Err(CommandError::GateFixed));
    table.open();
    table.run_day();
    assert_eq!(table.world.trouble, None);
    assert_eq!(table.world.flights.get(flight).stand, from);
}

#[test]
fn a_broken_motor_stops_its_belt_until_it_is_mended() {
    let mut table = table_with(TroubleKind::Motor);
    table.open();
    let failing = table.world.failing.expect("a belt smokes from the morning");
    let line = |table: &Table| {
        let part = table.world.layout.part_at(failing.cell).expect("the belt is there");
        let id =
            part.lines.iter().find(|id| **id != sim::line::NO_LINE).expect("a belt has a line");
        table.world.network.line(*id).travel
    };
    table.run(failing.at + 1);
    let stood = line(&table);
    table.run(failing.until - failing.at - 2);
    assert_eq!(line(&table), stood);
    table.run(20);
    assert!(line(&table) > stood);
    table.run_day();
    let stages = [Stage::Soon, Stage::Begins, Stage::Ends];
    assert_eq!(told(&table), stages.map(|stage| (TroubleKind::Motor, stage)));
}

#[test]
fn a_new_belt_has_a_new_motor() {
    // The same belt drawn over the old one costs nothing, a better one its price.
    for (kind, price) in [(Belt, 0), (FastBelt, 1)] {
        let mut table = table_with(TroubleKind::Motor);
        table.open();
        let failing = table.world.failing.expect("a belt smokes");
        let old = table.world.layout.part_at(failing.cell).expect("it is there").spec.clone();
        let money = table.world.books.money;
        table.place(vec![at(kind, failing.cell.x, failing.cell.y, old.dir)]);
        assert_eq!(table.world.failing, None);
        assert_eq!(table.world.books.money < money, price > 0);
        table.run_day();
        let stages = [Stage::Soon, Stage::Ends];
        assert_eq!(told(&table), stages.map(|stage| (TroubleKind::Motor, stage)));
        assert_eq!(table.delivered("PH"), 26);
    }
}

#[test]
fn a_strike_brings_all_bags_at_once_and_in_time() {
    let mut table = table_with(TroubleKind::Strike);
    let Some(Trouble::Strike { hall, from, until }) = table.world.trouble else {
        panic!("no strike")
    };
    let calm = Table::new(bare());
    for (id, flight) in table.world.flights.active() {
        let before = calm.world.flights.get(id);
        assert_eq!(flight.arrivals.len(), before.arrivals.len());
        let struck = flight.arrivals.iter().any(|bag| (from..until).contains(&bag.tick));
        assert!(!struck || flight.source != hall);
        assert!(flight.arrivals.iter().all(|bag| bag.tick < flight.close));
    }
    table.open();
    table.run_day();
    let stages = [Stage::Begins, Stage::Ends];
    assert_eq!(told(&table), stages.map(|stage| (TroubleKind::Strike, stage)));
}

#[test]
fn a_team_adds_bags_that_look_the_same() {
    let table = table_with(TroubleKind::Team);
    let Some(Trouble::Team { flight, bags, .. }) = table.world.trouble else { panic!("no team") };
    let calm = Table::new(bare());
    let (now, before) = (table.world.flights.get(flight), calm.world.flights.get(flight));
    assert_eq!(now.arrivals.len(), before.arrivals.len() + bags as usize);
    assert_eq!(now.arrivals.iter().filter(|bag| bag.team).count(), bags as usize);
}

#[test]
fn the_board_warns_until_the_trouble_is_over() {
    let kinds = [
        (TroubleKind::Fog, false),
        (TroubleKind::GateChange, true),
        (TroubleKind::Motor, true),
        (TroubleKind::Strike, true),
        (TroubleKind::Team, true),
    ];
    for (kind, goes_by) in kinds {
        let mut table = table_with(kind);
        assert!(!table.world.is_trouble_over(), "{kind:?} is announced the night before");
        table.open();
        let mut seen = vec![table.world.is_trouble_over()];
        while table.world.time == Time::Day {
            table.run(1);
            if table.world.time == Time::Day {
                seen.push(table.world.is_trouble_over());
            }
        }
        assert!(!seen[0], "{kind:?} is announced in the morning");
        assert!(seen.is_sorted(), "{kind:?} comes back after it was over");
        assert_eq!(seen.last(), Some(&goes_by), "{kind:?} in the evening");
    }
    assert!(Table::new(bare()).world.is_trouble_over());
}

#[test]
fn kinds_take_turns_with_quiet_days_between() {
    let mut table = Table::new(with(&[TroubleKind::Fog, TroubleKind::Motor]));
    let mut seen = Vec::new();
    for _ in 0..4 {
        seen.push(table.world.trouble.map(Trouble::kind));
        table.open();
        table.run_day();
    }
    assert_eq!(seen, [Some(TroubleKind::Fog), None, Some(TroubleKind::Motor), None]);
}

#[test]
fn a_new_contract_never_puts_two_flights_on_one_stand() {
    for kind in [TroubleKind::GateChange, TroubleKind::Fog] {
        for seed in 1..20 {
            let content = Arc::new(with(&[kind]));
            let mut world = World::new(Arc::clone(&content), seed);
            while let Some(contract) = world.books.offers.first().cloned() {
                // The player moves whatever can be moved into the way of the new flight.
                for flight in world.flights.active().map(|(id, _)| id).collect::<Vec<_>>() {
                    for stand in 0..content.airport.stands.len() as u8 {
                        let _ = world.apply(Command::MoveFlight { flight, stand });
                    }
                }
                world.apply(Command::SignContract { contract }).unwrap();
                let is_free = |(id, f): (u8, &sim::flight::Flight)| world.flights.fits(id, f.stand);
                assert!(world.flights.active().all(is_free), "{kind:?} with seed {seed}");
                world.apply(Command::OpenDay).unwrap();
                while world.time == Time::Day {
                    world.step();
                }
            }
        }
    }
}

#[test]
fn trouble_survives_a_save() {
    for kind in [TroubleKind::Motor, TroubleKind::Fog, TroubleKind::Team, TroubleKind::Strike] {
        let mut table = table_with(kind);
        table.open();
        table.run(900);
        let content = Arc::clone(&table.world.content);
        let mut loaded = World::from_json(content, &table.world.to_json()).unwrap();
        while loaded.time == Time::Day {
            loaded.step();
        }
        table.run_day();
        assert_eq!(loaded.to_json(), table.world.to_json(), "{kind:?}");
    }
}

#[test]
fn the_tip_points_at_the_place_of_the_biggest_loss() {
    // GG rides to the gate of PH as well.
    let mut content = bare();
    flight(&mut content, "GG").source = 0;
    let mut table = Table::new(content);
    table.belts(Belt, &[(1, 5), (8, 5), (8, 1)]);
    table.open();
    table.run_day();
    let tip = table.world.report().and_then(|report| report.tip.clone());
    let Some(Tip::Loss { damage }) = tip else { panic!("{tip:?}") };
    let gg = table.world.content.flight_id("GG").unwrap();
    assert_eq!((damage.why.cause, damage.why.flights), (Cause::GateCut, vec![gg]));
    assert!(damage.bags > 10);
}

#[test]
fn after_a_clean_day_the_tip_is_about_the_nearest_medal() {
    let mut content = bare();
    content.airport.medals.on_time = [1, 2, 3];
    content.airport.medals.energy = [9000, 9000, 9000];
    content.airport.medals.compact = [1, 2, 5000];
    for contract in &mut content.airport.contracts {
        contract.flights.retain(|code| code == "PH");
    }
    let mut table = Table::new(content);
    table.belts(Belt, &[(1, 5), (8, 5), (8, 1)]);
    // Nobody ever comes along here.
    table.belts(Belt, &[(12, 12), (20, 12)]);
    table.open();
    table.run_day();
    let tip = table.world.report().and_then(|report| report.tip.clone());
    assert_eq!(table.lost(), []);
    let Some(Tip::Medal { medal: Medal::Compact, level: 3, fields, quiet: Some(quiet), .. }) = tip
    else {
        panic!("{tip:?}")
    };
    assert_eq!((quiet.cell.y, quiet.bags), (12, 0));
    assert!(fields > 0);
}
