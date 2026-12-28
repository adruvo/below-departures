//! Bags with a ribbon, and what comes to light in an airport and lies on its shelf.

use std::collections::BTreeSet;

use serde_json::Value;
use sim::cause::Cause;
use sim::event::Loss;
use sim::grid::{Cell, Dir};
use sim::incident::{Effect, EffectDef, End};
use sim::keepsake::{Deed, found, returned};
use sim::part::{Config, PartKind};
use sim::rule::{Condition, Rule};
use sim::world::World;
use sim::{Command, CommandError};

use crate::calendar::{day, evening_of};
use crate::table::{at, belts, content, read};

fn lay(world: &mut World, cell: Cell) {
    let place = vec![at(PartKind::Belt, cell.x, cell.y, Dir::East)];
    world.apply(Command::Edit { remove: Vec::new(), place }).unwrap();
}

fn has(world: &World, flag: &str) -> bool {
    world.books.memory.flags.contains(flag)
}

/// First cell of the ground on which something has to lie.
fn spot(world: &World, id: &str) -> Cell {
    let Deed::Lay { area } = world.content.keepsakes[id].deed else { panic!("{id} lies nowhere") };
    area.cells().next().unwrap()
}

#[test]
fn the_airport_remembers_what_became_of_a_ribbon() {
    let (_, mut world) = evening_of("puddleton", "yellow_circle");
    let is_ribbon = |effect: &Effect| matches!(effect, Effect::Bring { .. });
    assert!(world.effects.iter().any(|active| is_ribbon(&active.effect)));
    let id = world.content.flight_id("GG").unwrap();
    let arrivals = &world.flights.get(id).arrivals;
    let marked: Vec<bool> = arrivals.iter().map(|bag| bag.marked).collect();
    assert_eq!(marked.iter().filter(|is_marked| **is_marked).count(), 1);
    assert!(marked.last().unwrap(), "it is always the last bag");
    day(&mut world);
    assert!(has(&world, &End::Home.flag("quill_first")));
    let ribbons = &world.report().unwrap().ribbons;
    assert_eq!(ribbons.len(), 1);
    assert_eq!(ribbons[0].end, End::Home);
}

/// The counter is where Harold wants to be: nobody pays for it, and no sign calls it a mistake.
#[test]
fn whoever_stays_as_it_wished_is_no_loss() {
    let (_, mut world) = evening_of("puddleton", "yellow_circle");
    let ribbon = Rule { condition: Condition::Marked, except: false, full: false };
    let mut sign = at(PartKind::Diverter, 4, 9, Dir::East);
    sign.config = Config::Rule(ribbon);
    let mut place = belts(PartKind::Belt, &[(1, 5), (1, 9), (8, 9), (8, 1)]);
    place.retain(|part| part.cell != sign.cell);
    place.extend([sign, at(PartKind::LostFound, 4, 10, Dir::South)]);
    world.apply(Command::Edit { remove: Vec::new(), place }).unwrap();
    assert!(world.faults().iter().all(|fault| fault.cause != Cause::SentAway));
    day(&mut world);
    let report = world.report().unwrap();
    assert_eq!(report.ribbons[0].end, End::Kept);
    assert_eq!(report.losses.get(&Loss::GivenUp), None);
    assert!(report.damages.iter().all(|damage| damage.why.place != Cell::new(4, 9)));
    let gg = world.content.flight_id("GG").unwrap();
    let flight = report.flights.iter().find(|flight| flight.flight == gg).unwrap();
    assert_eq!(flight.loaded, 1, "the others go to the wrong gate");
}

#[test]
fn a_rule_can_ask_for_the_ribbon() {
    let mut bag = sim::bag::Bag::new(sim::bag::BagKind::Trolley, 0, 0, 1);
    let rule = Rule { condition: Condition::Marked, except: false, full: false };
    let flights = evening_of("puddleton", "yellow_circle").1.flights;
    assert!(!rule.matches(&bag, &flights));
    bag.marked = true;
    assert!(rule.matches(&bag, &flights), "a ribbon is seen before the tag is read");
}

#[test]
fn nothing_comes_to_light_before_somebody_mentioned_it() {
    let (_, mut world) = evening_of("puddleton", "yellow_circle");
    let shoe = spot(&world, "left_shoe");
    lay(&mut world, shoe);
    day(&mut world);
    assert!(!has(&world, &found("left_shoe")));

    let (_, mut world) = evening_of("puddleton", "three_hours_early");
    assert!(world.has_heard_of(&world.content.keepsakes["left_shoe"]));
    day(&mut world);
    assert!(world.report().unwrap().found.is_empty(), "nothing lies there");
    lay(&mut world, shoe);
    day(&mut world);
    assert_eq!(world.report().unwrap().found, ["left_shoe"]);
    day(&mut world);
    assert!(world.report().unwrap().found.is_empty(), "once is enough");
    let shoe = Command::GiveBack { keepsake: "left_shoe".to_owned() };
    assert_eq!(world.check(&shoe), Err(CommandError::NotNow), "its owner lives elsewhere");
}

#[test]
fn an_owner_gets_it_back_once() {
    let (_, mut world) = evening_of("alpine_halt", "smoke_below");
    let ski = Command::GiveBack { keepsake: "single_ski".to_owned() };
    assert_eq!(world.check(&ski), Err(CommandError::NotNow), "nobody has found it");
    world.books.memory.flags.insert(found("single_ski"));
    world.apply(ski.clone()).unwrap();
    assert!(has(&world, &returned("single_ski")));
    assert_eq!(world.check(&ski), Err(CommandError::NotNow));
}

#[test]
fn an_empty_tape_is_worth_a_map() {
    let (_, mut world) = evening_of("alpine_halt", "red_tape");
    day(&mut world);
    assert_eq!(world.report().unwrap().found, ["slope_map"]);
}

/// Every flag that an effect somewhere below sets.
fn flags_in(value: &Value) -> Vec<String> {
    if value["do"] == "flag" {
        return vec![value["flag"].as_str().unwrap().to_owned()];
    }
    match value {
        Value::Object(fields) => fields.values().flat_map(flags_in).collect(),
        Value::Array(list) => list.iter().flat_map(flags_in).collect(),
        _ => Vec::new(),
    }
}

/// A step that waits for a flag nobody ever sets would never happen.
#[test]
fn whatever_a_story_waits_for_can_happen() {
    let stories: Value = serde_json::from_str(&read("stories.json")).unwrap();
    let mut set = BTreeSet::new();
    let mut asked = BTreeSet::new();
    for (story, steps) in stories.as_object().unwrap() {
        for (step, value) in steps.as_object().unwrap() {
            let text = value.to_string();
            if text.contains(r#""do":"bring""#) {
                set.extend(End::ALL.map(|end| end.flag(&format!("{story}_{step}"))));
            }
            set.extend(flags_in(value));
            for word in ["flags", "unless"] {
                let flags = value["when"][word].as_array().into_iter().flatten();
                asked.extend(flags.map(|flag| flag.as_str().unwrap().to_owned()));
            }
        }
    }
    for airport in [
        "puddleton",
        "alpine_halt",
        "costa_mirage",
        "old_harbour",
        "fogmoor",
        "dune_gate",
        "aurora_north",
    ] {
        for contract in &content(airport).airport.contracts {
            for thanks in &contract.thanks {
                if let EffectDef::Flag { flag } = thanks {
                    set.insert(flag.clone());
                }
            }
        }
    }
    assert!(asked.is_subset(&set), "{asked:?}");
}
