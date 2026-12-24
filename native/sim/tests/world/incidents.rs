//! Things that ask for an answer while the airport is open. Every one of them is a piece of JSON, as an
//! airport file can have it: nothing here has a line of its own in the rules.

use std::sync::Arc;

use sim::content::Content;
use sim::grid::Cell;
use sim::incident::{Effect, SILENCE, Target};
use sim::part::PartKind::Belt;
use sim::replay::Replay;
use sim::units::seconds;
use sim::world::{Time, World};
use sim::{Command, CommandError, Event};

use crate::table::{Table, bare, read};

/// Puddleton with some incidents of its own. The names in them are those of its file.
fn with(incidents: &str) -> Content {
    let text = |path: &str| {
        let text = read(path);
        if path != "airports/puddleton.json" {
            return text;
        }
        let mut file: serde_json::Value = serde_json::from_str(&text).unwrap();
        file["incidents"] = serde_json::from_str(incidents).unwrap();
        file.to_string()
    };
    let mut content = Content::read("puddleton", text).unwrap();
    let like = bare().airport;
    let airport = &mut content.airport;
    airport.built.clear();
    (airport.parcels, airport.flights, airport.solid) = (like.parcels, like.flights, like.solid);
    (airport.money, airport.parts, airport.most) = (like.money, like.parts, like.most);
    airport.troubles = None;
    content
}

/// Both flights reach their gates.
fn table(incidents: &str) -> Table {
    let mut table = Table::new(with(incidents));
    table.belts(Belt, &[(1, 5), (8, 5), (8, 1)]);
    table
}

fn decide(incident: &str, choice: &str) -> Command {
    Command::Decide {
        incident: incident.to_owned(),
        choice: choice.to_owned(),
        on: Target::default(),
    }
}

fn effects(world: &World) -> Vec<Effect> {
    world.effects.iter().map(|active| active.effect.clone()).collect()
}

/// Call 2: twelve passengers are still in the pool.
const CAPTAIN: &str = r#"{"captain": {
    "when": {"day": 1},
    "asks": {"rings": {"at": 30, "seconds": 15}, "choices": [
        {"id": "wait", "effects": [{"do": "later", "seconds": 20, "flight": "PH"}]},
        {"id": "leave", "effects": [{"do": "flag", "flag": "left_twelve"}]}
    ]}
}}"#;

#[test]
fn a_captain_asks_and_the_door_stays_open() {
    let mut table = table(CAPTAIN);
    let ph = table.world.content.flight_id("PH").unwrap();
    let close = table.world.flights.get(ph).close;
    assert_eq!(table.world.check(&decide("captain", "wait")), Err(CommandError::NotNow));
    assert!(!table.world.is_incident_known("captain"));
    table.open();
    table.run(seconds(29));
    assert!(!table.world.is_incident_known("captain"), "a call says nothing before it rings");
    table.run(seconds(2));
    assert!(table.events.contains(&Event::Rings { incident: "captain".into() }));
    let unknown = table.world.check(&decide("captain", "sing"));
    assert_eq!(unknown, Err(CommandError::NothingThere));
    let before = table.world.flights.get(ph).clone();
    table.world.apply(decide("captain", "wait")).unwrap();
    let after = table.world.flights.get(ph).clone();
    assert_eq!((after.open, after.close), (before.open, close + seconds(20)));
    assert_eq!((after.next, after.loaded, after.arrivals), {
        (before.next, before.loaded, before.arrivals)
    });
    assert_eq!(table.world.apply(decide("captain", "leave")), Err(CommandError::NotNow));
    table.run_day();
    assert_eq!(table.delivered("PH"), 26);
    assert!(table.world.incident("captain").is_none(), "nobody calls twice");
    assert!(table.world.books.memory.seen.contains("captain"));
}

#[test]
fn not_picking_up_is_an_answer() {
    let mut table = table(CAPTAIN);
    table.open();
    table.run(seconds(46));
    let answer = table.world.incident("captain").unwrap().answer.clone();
    assert_eq!(answer.as_deref(), Some(SILENCE));
    assert_eq!(table.world.apply(decide("captain", "wait")), Err(CommandError::NotNow));
    assert_eq!((effects(&table.world), table.world.books.memory.flags.len()), (vec![], 0));
}

/// Call 5: an ice cart pays for its place, and there is one thing nobody can afford.
#[test]
fn an_answer_moves_money_and_is_remembered() {
    let mut table = table(
        r#"{"ice_cart": {"when": {"day": 1}, "asks": {"rings": {"at": 5, "seconds": 15}, "choices": [
            {"id": "rent", "effects": [{"do": "money", "amount": 600}, {"do": "stamps", "count": 1},
                {"do": "flag", "flag": "ice_cart"}]},
            {"id": "buy", "effects": [{"do": "money", "amount": -90000000}]}
        ]}}}"#,
    );
    table.open();
    table.run(seconds(6));
    let (money, stamps) = (table.world.books.money, table.world.books.stamps);
    assert_eq!(table.world.apply(decide("ice_cart", "buy")), Err(CommandError::TooExpensive));
    table.world.apply(decide("ice_cart", "rent")).unwrap();
    let books = &table.world.books;
    assert_eq!((books.money, books.stamps), (money + 600, stamps + 1));
    assert!(books.memory.flags.contains("ice_cart"));
}

/// A call that waits for what was said on another evening.
#[test]
fn what_was_said_comes_back_later() {
    let mut table = table(
        r#"{
        "wish_me_luck": {"when": {"day": 1}, "asks": {"rings": {"at": 5, "seconds": 5}, "choices": [
            {"id": "luck", "effects": [{"do": "flag", "flag": "luck"}]}]}},
        "choir": {"when": {"day": 2, "flags": ["luck"]}, "effects": [
            {"do": "crowd", "bags": 10, "flight": "PH"}, {"do": "close_desks", "seconds": 8, "hall": "hall_1"}]},
        "nobody": {"when": {"day": 2, "unless": ["luck"]}, "effects": [{"do": "later", "seconds": 5}]}
        }"#,
    );
    assert_eq!(effects(&table.world), []);
    table.open();
    table.run(seconds(6));
    table.world.apply(decide("wish_me_luck", "luck")).unwrap();
    table.run_day();
    let ids: Vec<&str> = table.world.incidents.iter().map(|one| one.id.as_str()).collect();
    assert_eq!(ids, ["choir"]);
    let effects = effects(&table.world);
    assert!(matches!(effects[..], [Effect::Crowd { bags: 10, .. }, Effect::CloseDesks { .. }]));
    let ph = table.world.content.flight_id("PH").unwrap();
    assert_eq!(table.world.flights.get(ph).arrivals.iter().filter(|bag| bag.team).count(), 10);
}

/// Every effect in the middle of a day, saved right after it: the day ends alike, and so does the replay.
#[test]
fn a_day_with_answers_can_be_saved_and_played_again() {
    let effects = [
        r#"{"do": "later", "seconds": 10}"#,
        r#"{"do": "later", "seconds": 10, "flight": "GG"}"#,
        r#"{"do": "other_gate", "flight": "GG"}"#,
        r#"{"do": "stop_belt", "seconds": 20}"#,
        r#"{"do": "close_desks", "seconds": 10}"#,
        r#"{"do": "crowd", "bags": 8}"#,
        r#"{"do": "crowd", "bags": 4, "flight": "PH"}, {"do": "close_desks", "seconds": 5}"#,
    ];
    for effect in effects {
        let content = Arc::new(with(&format!(
            r#"{{"call": {{"when": {{"day": 1}}, "asks": {{"rings": {{"at": 12, "seconds": 15}}, "choices": [
                {{"id": "yes", "effects": [{effect}]}}]}}}}}}"#
        )));
        let mut table = Table { world: World::new(Arc::clone(&content), 1), events: Vec::new() };
        table.belts(Belt, &[(1, 5), (8, 5), (8, 1)]);
        table.open();
        table.run(seconds(14));
        let calm = table.world.clone();
        table.world.apply(decide("call", "yes")).unwrap();
        assert!(!table.world.effects.is_empty(), "{effect} finds somebody");
        table.run(seconds(3));
        let mut loaded = World::from_json(Arc::clone(&content), &table.world.to_json()).unwrap();
        loaded.run_until(u32::MAX);
        table.run_day();
        assert_eq!(loaded.to_json(), table.world.to_json(), "{effect}");
        assert_ne!(calm.flights.now, table.world.clock);
        let replay: Replay = loaded.replay();
        let again = replay.run(Arc::clone(&content)).unwrap();
        assert_eq!(again.time, Time::Night);
        assert_eq!(again.books, table.world.books, "{effect}");
    }
}

/// Ines holds one door a day, whichever the player points at. She is there on every day once she was hired.
#[test]
fn a_person_on_shift_does_one_thing_a_day_when_the_player_says_so() {
    let mut table = table(
        r#"{
        "hire": {"when": {"day": 1}, "asks": {"choices": [
            {"id": "ines", "effects": [{"do": "flag", "flag": "ines"}]}]}},
        "ines": {"when": {"flags": ["ines"]}, "again": true, "asks": {
            "rings": {"at": 0, "seconds": 100}, "choices": [
            {"id": "hold", "effects": [{"do": "later", "seconds": 20}]}]}}
        }"#,
    );
    table.world.apply(decide("hire", "ines")).unwrap();
    table.open();
    table.run_day();
    for _ in 2..4 {
        let flight = table.world.content.flight_id("PH");
        let hold = |flight| Command::Decide {
            incident: "ines".into(),
            choice: "hold".into(),
            on: Target { flight, ..Target::default() },
        };
        assert_eq!(table.world.check(&hold(flight)), Err(CommandError::NotNow));
        table.open();
        table.run(seconds(20));
        let close = table.world.flights.get(flight.unwrap()).close;
        assert_eq!(table.world.check(&hold(Some(90))), Err(CommandError::NothingThere));
        table.world.apply(hold(flight)).unwrap();
        assert_eq!(table.world.flights.get(flight.unwrap()).close, close + seconds(20));
        assert_eq!(table.world.check(&hold(flight)), Err(CommandError::NotNow), "once a day");
        table.run_day();
    }
}

/// A goose sits on the belt somebody points at, and nothing passes until it gets up.
#[test]
fn a_goose_sits_where_the_player_wants() {
    let mut table = table(
        r#"{"harold": {"when": {"day": 1}, "again": true, "asks": {"rings": {"at": 0, "seconds": 90},
            "choices": [{"id": "sit", "effects": [{"do": "stop_belt", "seconds": 20}]}]}}}"#,
    );
    table.open();
    table.run(seconds(20));
    let sit = |x, y| Command::Decide {
        incident: "harold".into(),
        choice: "sit".into(),
        on: Target { cell: Some(Cell::new(x, y)), ..Target::default() },
    };
    assert_eq!(table.world.check(&sit(4, 1)), Err(CommandError::NothingThere), "no belt");
    table.world.apply(sit(8, 3)).unwrap();
    let belts = |table: &Table| table.world.failing().map(|(cell, ..)| cell).collect::<Vec<_>>();
    assert_eq!(belts(&table), [Cell::new(8, 3)]);
    table.run(seconds(21));
    assert_eq!(belts(&table), []);
}

/// The quiet passenger: a page on the first evening, and what was said there decides which step comes at
/// the next airport.
const STORY: &str = r#"{"quiet": {
    "seen": {"airport": "puddleton", "when": {"day": 2}, "asks": {"choices": [
        {"id": "wave", "effects": [{"do": "flag", "flag": "waved"}, {"do": "money", "amount": 50}]},
        {"id": "work"}], "silence": [{"do": "flag", "flag": "missed_him"}]}},
    "postcard": {"airport": "alpine_halt", "when": {"seen": ["quiet_seen"], "flags": ["waved"]},
        "asks": {"choices": [{"id": "keep"}]}},
    "nobody": {"airport": "alpine_halt", "when": {"seen": ["quiet_seen"], "unless": ["waved"]},
        "effects": [{"do": "later", "seconds": 5}]}
}}"#;

fn in_a_story(airport: &str) -> World {
    let text = |path: &str| if path == "stories.json" { STORY.to_owned() } else { read(path) };
    World::new(Arc::new(Content::read(airport, text).unwrap()), 1)
}

#[test]
fn a_story_goes_on_at_the_next_airport() {
    let names =
        |world: &World| world.incidents.iter().map(|one| one.id.clone()).collect::<Vec<String>>();
    for (answer, next) in [(Some("wave"), "quiet_postcard"), (None, "quiet_nobody")] {
        let mut first = in_a_story("puddleton");
        assert_eq!(names(&first), <[String; 0]>::default());
        first.apply(Command::OpenDay).unwrap();
        first.run_until(u32::MAX);
        assert_eq!(names(&first), ["quiet_seen"]);
        assert!(first.question("quiet_seen").is_some(), "a page is read at night");
        let money = first.books.money;
        if let Some(answer) = answer {
            first.apply(decide("quiet_seen", answer)).unwrap();
            assert_eq!(first.books.money, money + 50);
            assert!(first.question("quiet_seen").is_none());
        }
        let content = Arc::clone(&first.content);
        let mut first = World::from_json(content, &first.to_json()).unwrap();
        first.apply(Command::OpenDay).unwrap();
        assert_eq!(first.books.money, money + if answer.is_some() { 50 } else { 0 }, "paid once");
        assert_eq!(first.books.memory.flags.contains("missed_him"), answer.is_none());

        let mut second = in_a_story("alpine_halt");
        assert_eq!(names(&second), <[String; 0]>::default(), "nobody was there before");
        let memory = first.books.memory.clone();
        let remember = Command::Remember { memory };
        second.apply(remember.clone()).unwrap();
        assert_eq!(names(&second), [next]);
        assert_eq!(second.check(&remember), Err(CommandError::NotNow));
        let content = Arc::clone(&second.content);
        assert_eq!(second.content.incident(next).unwrap().story.as_deref(), Some("quiet"));
        assert_eq!(names(&second.replay().run(content).unwrap()), [next]);
    }
}

/// Lady Philippa Wren says thanks for a wish once, and the ghost of her aunt comes because of it.
#[test]
fn a_wish_is_paid_once_and_a_story_knows_of_it() {
    let mut content = with(
        r#"{"aunt": {"when": {"pleased": ["first_light"], "flags": ["slow_tea"]},
            "effects": [{"do": "later", "seconds": 5}]}}"#,
    );
    let first = &mut content.airport.contracts[0];
    let contract = first.id.clone();
    let thanks = r#"[{"do": "stamps", "count": 1}, {"do": "money", "amount": 80},
        {"do": "flag", "flag": "slow_tea"}]"#;
    first.thanks = serde_json::from_str(thanks).unwrap();
    let mut world = World::new(Arc::new(content), 1);
    let (money, stamps) = (world.books.money, world.books.stamps);
    assert!(world.please(&contract));
    assert!(!world.please(&contract), "once in a career");
    assert!(!world.please("nobody"));
    assert_eq!((world.books.money, world.books.stamps), (money + 80, stamps + 1));
    world.apply(Command::OpenDay).unwrap();
    world.run_until(u32::MAX);
    assert_eq!(world.incidents[0].id, "aunt");
}

#[test]
fn a_file_with_a_mistake_is_not_played() {
    let choices = |list: &str| {
        format!(
            r#"{{"call": {{"when": {{}}, "asks": {{"rings": {{"at": 1, "seconds": 9}}, "choices": [{list}]}}}}}}"#
        )
    };
    let wrong = [
        r#"{"nothing": {"when": {}}}"#.to_owned(),
        r#"{"never": {"effects": [{"do": "later", "seconds": 9}]}}"#.to_owned(),
        r#"{"after": {"when": {"after": ["moon"]}, "effects": [{"do": "later", "seconds": 9}]}}"#
            .to_owned(),
        r#"{"who": {"when": {}, "effects": [{"do": "later", "seconds": 9, "flight": "ZZ"}]}}"#
            .to_owned(),
        r#"{"what": {"when": {}, "effects": [{"do": "sing"}]}}"#.to_owned(),
        choices(""),
        choices(r#"{"id": "a"}, {"id": "a"}"#),
        choices(r#"{"id": "silence"}"#),
        choices(r#"{"id": "a"}, {"id": "b"}, {"id": "c"}, {"id": "d"}"#),
    ];
    for incidents in wrong {
        let text = |path: &str| {
            let text = read(path);
            let list = format!("{{\"incidents\": {incidents},");
            if path.starts_with("airports") { text.replacen('{', &list, 1) } else { text }
        };
        assert!(Content::read("puddleton", text).is_err(), "{incidents}");
    }
}
