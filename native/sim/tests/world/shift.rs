//! People on shift, each of whom does one thing a day, and calls that wait until the hall is quiet.

use std::sync::Arc;

use sim::grid::Cell;
use sim::incident::{Effect, IncidentDef, Shift, Target};
use sim::part::PartKind::Belt;
use sim::units::seconds;
use sim::world::World;
use sim::{Command, CommandError, Event};

use crate::table::{Table, bare};

/// Everybody on shift from the first day on. Both flights reach their gates.
fn table(people: &[&str]) -> Table {
    let mut content = bare();
    let people: Vec<_> = people.iter().map(|id| serde_json::json!({"id": id})).collect();
    let shift = serde_json::json!({"seats": 2, "people": people});
    content.airport.shift = Some(serde_json::from_value::<Shift>(shift).unwrap());
    content.airport.troubles = None;
    let mut table = Table::new(content);
    table.belts(Belt, &[(1, 5), (8, 5), (8, 1)]);
    table
}

fn call(id: &str, on: Target) -> Command {
    Command::Decide { incident: id.into(), choice: "go".into(), on }
}

fn at(x: i16, y: i16) -> Target {
    Target { cell: Some(Cell::new(x, y)), ..Target::default() }
}

#[test]
fn a_runner_brings_ten_bags_of_one_flight_to_its_gate() {
    let mut table = table(&["bo_larkin"]);
    let ph = table.world.content.flight_id("PH").unwrap();
    assert_eq!(table.world.check(&call("bo_larkin", at(8, 3))), Err(CommandError::NothingThere));
    table.open();
    assert_eq!(table.world.pointed("bo_larkin", Cell::new(8, 3)), None, "nothing lies there yet");
    assert_eq!(
        table.world.check(&call("bo_larkin", Target::default())),
        Err(CommandError::NothingThere)
    );
    // A belt that leads nowhere fills with bags of both flights.
    table.world.apply(Command::Edit { remove: vec![Cell::new(8, 2)], place: Vec::new() }).unwrap();
    table.run(seconds(45));
    let pointed = table.world.pointed("bo_larkin", Cell::new(8, 3)).unwrap();
    let here = table.world.bags.len();
    table.world.apply(call("bo_larkin", pointed.on)).unwrap();
    assert!((2..=16).contains(&pointed.bags), "{pointed:?}");
    assert_eq!(table.world.bags.len(), here - pointed.bags as usize, "they are in his hands");
    assert_eq!(
        table.world.check(&call("bo_larkin", at(8, 4))),
        Err(CommandError::NotNow),
        "once a day"
    );
    table.run(seconds(5));
    let content = Arc::clone(&table.world.content);
    let mut loaded = World::from_json(content, &table.world.to_json()).unwrap();
    table.run(seconds(4));
    let loaded_by_now = |world: &World| world.flights.get(pointed.helps.unwrap()).loaded;
    assert_eq!(loaded_by_now(&table.world), 0);
    table.run(seconds(1) + 1);
    assert_eq!(loaded_by_now(&table.world), pointed.bags);
    assert_eq!(pointed.helps, Some(ph));
    loaded.run_until(table.world.clock);
    assert_eq!(loaded.to_json(), table.world.to_json());
}

#[test]
fn a_mechanic_makes_a_belt_run_twice_as_fast_and_wakes_a_dead_motor() {
    let loaded = |is_called: bool| {
        let mut table = table(&["gustav_rehn"]);
        table.open();
        table.run(seconds(12));
        if is_called {
            table.world.apply(call("gustav_rehn", at(4, 5))).unwrap();
        }
        table.run(seconds(12));
        table.world.flights.active().map(|(_, flight)| flight.loaded + flight.lost).sum::<u32>()
    };
    assert!(loaded(true) > loaded(false), "{} and {}", loaded(true), loaded(false));
    let mut table = table(&["gustav_rehn", "harold"]);
    table.open();
    table.run(seconds(12));
    let stop = Effect::StopBelt { cell: Some(Cell::new(6, 5)), at: 1, until: seconds(60) };
    table.world.effects.push(sim::incident::Active { by: "motor".into(), number: 9, effect: stop });
    assert_eq!(table.world.failing().count(), 1);
    table.world.apply(call("gustav_rehn", at(4, 5))).unwrap();
    assert_eq!(table.world.failing().count(), 0);
}

#[test]
fn nothing_passes_where_a_goose_sits() {
    let mut table = table(&["harold"]);
    table.open();
    table.run(seconds(20));
    assert_eq!(table.world.check(&call("harold", at(4, 1))), Err(CommandError::NothingThere));
    table.world.apply(call("harold", at(8, 3))).unwrap();
    let arrived = |table: &Table| table.delivered("PH") + table.lost().len();
    table.run(1);
    let before = arrived(&table);
    table.run(seconds(29));
    assert_eq!(arrived(&table), before);
    table.run(seconds(10));
    assert!(arrived(&table) > before, "it gets up again");
    assert!(
        table
            .events
            .iter()
            .any(|event| matches!(event, Event::Incident { incident, .. } if incident == "harold"))
    );
}

#[test]
fn the_player_says_who_stands_there_tomorrow() {
    let mut table = table(&["gustav_rehn", "bo_larkin", "ines_vidal", "mrs_pell"]);
    let shift = |people: &[&str]| Command::Shift {
        people: people.iter().map(|id| (*id).to_owned()).collect(),
    };
    assert_eq!(
        table.world.on_shift(),
        ["gustav_rehn", "bo_larkin"],
        "the first two come by themselves"
    );
    for wrong in
        [&["harold"][..], &["bo_larkin", "bo_larkin"], &["gustav_rehn", "bo_larkin", "mrs_pell"]]
    {
        assert_eq!(table.world.check(&shift(wrong)), Err(CommandError::NothingThere));
    }
    table.world.apply(shift(&["ines_vidal", "mrs_pell"])).unwrap();
    table.open();
    assert_eq!(table.world.check(&shift(&[])), Err(CommandError::NotNow));
    table.run(seconds(5));
    assert_eq!(
        table.world.check(&call("bo_larkin", at(8, 3))),
        Err(CommandError::NotNow).or(Err(CommandError::NothingThere))
    );
    // Beside the gate and beside the opening is near enough.
    let door = table.world.pointed("ines_vidal", Cell::new(9, 2)).unwrap();
    let close = table.world.flights.get(door.helps.unwrap()).close;
    table.world.apply(call("ines_vidal", door.on)).unwrap();
    assert_eq!(table.world.flights.get(door.helps.unwrap()).close, close + seconds(8));
    let hall = table.world.pointed("mrs_pell", Cell::new(1, 6)).unwrap();
    table.world.apply(call("mrs_pell", hall.on)).unwrap();
    table.run_day();
    assert_eq!(table.world.on_shift(), ["ines_vidal", "mrs_pell"], "until somebody else is chosen");
}

/// A captain rings when no belt is jammed, and asks about the first plane that every answer still helps.
#[test]
fn a_call_waits_for_a_quiet_hall() {
    let captain = r#"{"when": {"day": 1}, "asks": {"rings": {"at": 10, "seconds": 10}, "about": "gate", "choices": [
        {"id": "wait", "effects": [{"do": "later", "seconds": 20}]},
        {"id": "leave", "effects": [{"do": "fewer", "bags": 5}]}]}}"#;
    // A jam needs its time.
    let later = captain.replace("\"at\": 10", "\"at\": 40");
    let ringing = |is_jammed: bool| {
        let mut content = bare();
        content.airport.troubles = None;
        let def: IncidentDef =
            serde_json::from_str(if is_jammed { &later } else { captain }).unwrap();
        content.airport.incidents.insert("captain".into(), def);
        let mut table = Table::new(content);
        // A short belt that leads nowhere is full soon.
        table.belts(Belt, if is_jammed { &[(1, 5), (4, 5)] } else { &[(1, 5), (8, 5), (8, 1)] });
        table.open();
        assert!(!table.world.books.memory.seen.contains("captain"), "nobody has heard it yet");
        for _ in 0..seconds(55) {
            table.run(1);
            let has_rung = table.world.books.memory.seen.contains("captain");
            assert!(has_rung || table.world.question("captain").is_none(), "asks before it rings");
        }
        table
    };
    let jammed = ringing(true);
    assert!(!jammed.world.books.memory.seen.contains("captain"), "it comes on another day");
    let mut table = ringing(false);
    assert!(table.world.books.memory.seen.contains("captain"));
    let rang = table.events.iter().filter(|event| matches!(event, Event::Rings { .. })).count();
    assert_eq!(rang, 1);
    let on = table.world.incident("captain").and_then(|incident| incident.on);
    assert_eq!(on.and_then(|on| on.flight), table.world.content.flight_id("PH"));
    table.run_day();
}

#[test]
fn some_stay_away_and_others_come_sooner() {
    let ticks = |effect: &str| {
        let mut content = bare();
        content.airport.troubles = None;
        let text = format!(r#"{{"when": {{"day": 1}}, "effects": [{effect}]}}"#);
        content.airport.incidents.insert("change".into(), serde_json::from_str(&text).unwrap());
        let world = World::new(Arc::new(content), 1);
        world.flights.get(0).arrivals.iter().map(|bag| bag.tick).collect::<Vec<_>>()
    };
    let usual = ticks(r#"{"do": "money", "amount": 1}"#);
    let fewer = ticks(r#"{"do": "fewer", "bags": 5, "flight": 0}"#);
    assert_eq!(fewer, usual[..usual.len() - 5]);
    let sooner = ticks(r#"{"do": "sooner", "seconds": 5, "flight": 0}"#);
    assert_eq!(sooner.len(), usual.len());
    assert!(sooner.iter().zip(&usual).all(|(new, old)| new <= old && old - new <= seconds(5)));
    assert!(sooner.windows(2).all(|pair| pair[0] < pair[1]));
}
