//! An airport that was saved in the middle of a day, and a game that has changed since. Names stay what they
//! were, whatever stands where in the files; what is gone comes back as money and stamps.

use std::collections::BTreeMap;
use std::sync::Arc;

use serde_json::{Value, json};
use sim::Command;
use sim::content::Content;
use sim::part::Config;
use sim::rule::Condition;
use sim::save::Settled;
use sim::world::{Time, World};

use crate::kept;
use crate::run::file;

const RUN: &str = "career_puddleton";
/// The day and the tick of it that is saved.
const DAY: u32 = 11;
const TICK: u32 = 3000;

type Change<'a> = &'a dyn Fn(&mut Value);

fn middle_of_a_day() -> World {
    let run = kept(RUN);
    let mut world = run.start.world();
    for order in &run.orders {
        while world.clock < order.clock && world.time == Time::Day {
            if world.books.day == DAY && world.flights.now == TICK {
                return world;
            }
            world.run_until(world.clock + 1);
        }
        world.apply(order.command.clone()).expect("it was possible then");
    }
    panic!("{RUN} has no day {DAY}");
}

/// The airport after somebody has worked on its file.
fn content(airport: &str, change: impl Fn(&mut Value)) -> Arc<Content> {
    let read = |path: &str| {
        if !path.starts_with("airports/") {
            return file(path);
        }
        let mut map = serde_json::from_str(&file(path)).unwrap();
        change(&mut map);
        // The evenings of a new career are not what these saves are about.
        map["evenings"] = Value::Bool(false);
        map.to_string()
    };
    Arc::new(Content::read(airport, read).expect("it is valid"))
}

/// Everything a number is kept for, in words.
fn meaning(world: &World) -> BTreeMap<String, String> {
    let airport = &world.content.airport;
    let flight = |id: &u8| airport.flights[usize::from(*id)].code.clone();
    let stand = |id: &u8| airport.stands[usize::from(*id)].id.clone();
    let mut words = BTreeMap::new();
    for id in world.bags.ids() {
        let bag = world.bags.get(id);
        let hall = &airport.sources[usize::from(bag.source)].id;
        words.insert(format!("bag {}", bag.serial), format!("{} {hall}", flight(&bag.flight)));
    }
    for (_, part) in world.layout.iter() {
        let Config::Rule(rule) = &part.spec.config else { continue };
        let mut asks: Vec<String> = match &rule.condition {
            Condition::Flight { flights } => flights.iter().map(flight).collect(),
            Condition::Gate { gates } => gates.iter().map(stand).collect(),
            other => vec![format!("{other:?}")],
        };
        asks.sort();
        words.insert(format!("rule at {:?}", part.spec.cell), asks.join(" "));
    }
    for (id, state) in world.flights.active() {
        let leaves = format!("{} {} of {}", stand(&state.stand), state.next, state.arrivals.len());
        words.insert(format!("flight {}", flight(&id)), leaves);
    }
    for (hall, queue) in airport.sources.iter().zip(&world.queues) {
        if !queue.is_empty() {
            words.insert(format!("queue {}", hall.id), queue.len().to_string());
        }
    }
    let owned = airport.parcels.iter().zip(world.layout.owned_parcels());
    for (parcel, _) in owned.filter(|(parcel, owned)| **owned && parcel.cost > 0) {
        words.insert(format!("land {}", parcel.id), String::new());
    }
    for group in &world.books.groups {
        words.insert(format!("unlock {}", airport.unlocks[*group].id), String::new());
    }
    words
}

/// Plays the day to its end and the next one, and saves in between.
fn plays_on(mut world: World) {
    let day = world.books.day;
    while world.books.day < day + 2 {
        if world.time == Time::Night {
            world.apply(Command::OpenDay).expect("a night can be ended");
        }
        world.run_until(world.clock + 700);
        world.audit().expect("every bag is accounted for");
        let again = World::from_json(Arc::clone(&world.content), &world.to_json()).unwrap();
        assert_eq!(again.settled, None);
        assert_eq!(again.to_json(), world.to_json());
    }
    assert!(world.report().is_some_and(|report| report.delivered > 0));
}

/// The save opened in an airport that has changed.
fn opened(world: &World, change: impl Fn(&mut Value)) -> World {
    let content = content(&world.content.airport.id, change);
    World::from_json(content, &world.to_json()).expect("no airport is lost")
}

fn list<'a>(map: &'a mut Value, key: &str) -> &'a mut Vec<Value> {
    map[key].as_array_mut().expect("it is a list")
}

#[test]
fn a_changed_file_changes_nothing_that_was_built() {
    let world = middle_of_a_day();
    let meant = meaning(&world);
    println!("{meant:?}");
    assert!(meant.keys().filter(|key| key.starts_with("bag")).count() > 50);
    assert!(meant.keys().filter(|key| key.starts_with("rule")).count() > 3);
    let hall = json!({"id": "new_hall", "cell": [0, 1], "dir": "east"});
    let land = json!({"id": "new_land", "area": [60, 0, 4, 4], "cost": 500});
    let changes: [(&str, Change); 6] = [
        ("nothing but a price", &|map| map["fee"] = json!(9)),
        ("one more piece of land", &|map| {
            map["size"] = json!([64, map["size"][1]]);
            list(map, "parcels").insert(0, land.clone());
        }),
        ("one more hall", &|map| list(map, "sources").insert(0, hall.clone())),
        ("flights in another order", &|map| list(map, "flights").reverse()),
        ("gates in another order", &|map| list(map, "stands").reverse()),
        ("unlocks in another order", &|map| list(map, "unlocks").reverse()),
    ];
    for (name, change) in changes {
        let now = opened(&world, change);
        assert_eq!(now.settled, None, "{name}: nothing is gone");
        assert_eq!((now.time, now.flights.now), (Time::Day, TICK), "{name}: the day goes on");
        assert_eq!(meaning(&now), meant, "{name}");
        assert_eq!(now.books.money, world.books.money, "{name}");
        plays_on(now);
    }
}

#[test]
fn a_pillar_where_a_part_stands_begins_the_day_again_and_pays_the_part_back() {
    let world = middle_of_a_day();
    let built = |world: &World| {
        let parts = world.layout.iter().map(|(_, part)| part.spec.clone());
        parts.filter(|spec| !spec.kind.is_fixed()).collect::<Vec<_>>()
    };
    let belt = built(&world).into_iter().find(|spec| spec.kind.is_belt()).unwrap();
    let now = opened(&world, |map| {
        list(map, "solid").push(json!([belt.cell.x, belt.cell.y, 1, 1]));
    });
    let cost = world.content.part(belt.kind).cost;
    let settled = Settled { parts: 1, money: cost, stamps: 0, day_again: true };
    assert_eq!(now.settled, Some(settled));
    assert_eq!((now.books.day, now.time), (DAY, Time::Night));
    assert_eq!(now.books.money, world.books.money + cost);
    assert_eq!(built(&now).len(), built(&world).len() - 1);
    assert!(now.bags.is_empty() && now.books.offers.is_empty(), "tonight's contract was signed");
    let rules = |world: &World| {
        let words = meaning(world).into_iter();
        words.filter(|(what, _)| what.starts_with("rule")).collect::<Vec<_>>()
    };
    assert_eq!(rules(&now), rules(&world));
    plays_on(now);
}

#[test]
fn what_the_game_has_no_more_is_paid_back() {
    let mut world = middle_of_a_day();
    world.run_until(u32::MAX);
    world.books.money = 50_000;
    let land = world.content.airport.parcels.iter().position(|parcel| parcel.id == "land_2");
    let land = land.unwrap();
    if !world.layout.owns_parcel(land) {
        world.apply(Command::BuyParcel { parcel: land }).unwrap();
    }
    if world.books.groups.is_empty() {
        world.books.stamps = 1;
        let group = world.books.choices(&world.content, world.seed)[0];
        world.apply(Command::Unlock { group }).unwrap();
    }
    let works = world.content.airport.works.iter();
    let work = works.clone().find(|work| {
        let is_head_start = world.content.airport.head_start.as_ref() == Some(&work.id);
        let is_needed = works.clone().any(|other| other.after.as_ref() == Some(&work.id));
        work.choice.is_none() && !is_head_start && !is_needed && !world.has_work(&work.id)
    });
    let work = work.unwrap().clone();
    world.apply(Command::Build { work: work.id.clone() }).unwrap();
    let unlock = world.content.airport.unlocks[world.books.groups[0]].clone();
    let price = world.content.airport.parcels[land].cost + work.cost;
    let now = opened(&world, |map| {
        list(map, "parcels").retain(|parcel| parcel["id"] != "land_2");
        list(map, "sources").retain(|hall| hall["cell"][1].as_i64() < Some(13));
        list(map, "unlocks").retain(|group| group["id"] != unlock.id.as_str());
        list(map, "works").retain(|other| other["id"] != work.id.as_str());
        for flight in list(map, "flights") {
            flight["source"] = json!("hall_1");
        }
    });
    let settled = now.settled.expect("something is gone");
    assert_eq!(settled.stamps, 1);
    assert_eq!(now.books.stamps, world.books.stamps + 1);
    assert!(settled.money >= price, "{settled:?}");
    assert_eq!(now.books.money, world.books.money + settled.money);
    assert!(!settled.day_again, "it was night anyway");
    assert!(!now.books.parts.contains(&unlock.parts[0]));
    plays_on(now);
}

/// Numbers from before the names mean what they meant then, however the files look today.
#[test]
fn a_save_without_names_is_read_by_the_order_of_its_time() {
    let world = middle_of_a_day();
    let airport = &world.content.airport;
    let mut old: Value = serde_json::from_str(&world.to_json()).unwrap();
    let table = old.as_object_mut().unwrap();
    for new in ["names", "revision", "land", "works"] {
        table.remove(new);
    }
    table.insert("version".into(), json!(4));
    table.insert("parcels".into(), json!(world.layout.owned_parcels()));
    table.insert("heat".into(), json!([[7, 3], [99_999, 1]]));
    table.insert("passes".into(), json!([]));
    let now = content(&airport.id, |map| {
        list(map, "flights").reverse();
        list(map, "stands").reverse();
        list(map, "parcels").reverse();
    });
    let now = World::from_json(now, &old.to_string()).unwrap();
    assert_eq!((now.settled, now.flights.now), (None, TICK));
    assert_eq!(meaning(&now), meaning(&world));
    plays_on(now);
}

#[test]
fn a_schedule_from_before_an_update_is_another_day_now() {
    let puddleton = content("puddleton", |_| {});
    let world = World::daily(&puddleton, 7);
    let same = Arc::clone(&world.content);
    assert!(World::from_json(same, &world.to_json()).is_ok());
    let now = content("puddleton", |map| map["fee"] = json!(9));
    let now = World::daily(&now, 7).content;
    let error = World::from_json(now, &world.to_json()).map(|_| ()).unwrap_err();
    assert_eq!(error, sim::save::LoadError::Outdated);
}
