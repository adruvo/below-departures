//! Files that went bad: a save with a few wrong numbers is refused, or it can be played to the
//! evening. It never stops the airport in the middle of the day.

use std::panic::{AssertUnwindSafe, catch_unwind};
use std::sync::Arc;

use serde_json::Value;
use sim::Command;
use sim::rng::Rng;
use sim::world::{Time, World};

use crate::kept;

/// Airports with everything that can stand in one.
const PLAYED: [&str; 3] = ["restless_fogmoor", "restless_dune_gate", "restless_aurora_north"];
const FILES: u32 = 300;
/// Numbers that break things: ends of a range, ends of a type, one too many.
const ODD: [i64; 12] = [
    -1,
    0,
    1,
    7,
    99,
    200,
    255,
    40_000,
    i32::MAX as i64,
    i32::MAX as i64 + 1,
    u32::MAX as i64,
    i64::MAX,
];
/// Ticks between two looks at every bag.
const LOOK: u32 = 300;

/// All places in a file that hold a value and no other places, and lists and tables too.
fn places(value: &Value, path: String, found: &mut Vec<String>) {
    match value {
        Value::Array(list) => {
            let inside = list.iter().enumerate();
            inside.for_each(|(at, one)| places(one, format!("{path}/{at}"), found));
        }
        Value::Object(table) => {
            table.iter().for_each(|(key, one)| places(one, format!("{path}/{key}"), found));
        }
        _ => {}
    }
    found.push(path);
}

/// Lists of a thousand bags must not hide the few numbers that everything hangs on: first a part
/// of the file is picked, then a place in it.
fn pick(file: &Value, rng: &mut Rng) -> String {
    let parts = file.as_object().expect("a save is a table");
    let parts: Vec<&String> = parts.keys().filter(|key| *key != "version").collect();
    let part = parts[rng.below(parts.len() as u32) as usize];
    let mut found = Vec::new();
    places(&file[part], format!("/{part}"), &mut found);
    found.swap_remove(rng.below(found.len() as u32) as usize)
}

fn spoil(file: &mut Value, rng: &mut Rng) -> String {
    let path = pick(file, rng);
    let odd = ODD[rng.below(ODD.len() as u32) as usize];
    let value = file.pointer_mut(&path).expect("it was just found");
    match value {
        Value::Number(number) => {
            let near = number.as_i64().unwrap_or_default().saturating_add(1);
            *value = Value::from(if rng.percent(30) { near } else { odd });
        }
        Value::Bool(yes) => *yes = !*yes,
        Value::Array(list) if !list.is_empty() => {
            let at = rng.below(list.len() as u32) as usize;
            if rng.percent(50) {
                list.remove(at);
            } else {
                list.push(list[at].clone());
            }
        }
        _ => *value = Value::Null,
    }
    let now = file.pointer(&path).expect("it is still there").to_string();
    format!("{path} is now {}", now.chars().take(60).collect::<String>())
}

/// Plays to the evening of the next day. `None` when the file is refused.
fn play(content: Arc<sim::content::Content>, text: &str) -> Option<()> {
    let mut world = World::from_json(Arc::clone(&content), text).ok()?;
    let day = world.books.day;
    while world.books.day < day + 2 {
        if world.time == Time::Night {
            world.apply(Command::OpenDay).expect("a night can be ended");
        }
        world.run_until(world.clock + LOOK);
        world.audit().expect("every bag is accounted for");
        let kept = world.to_json();
        let again = World::from_json(Arc::clone(&content), &kept).expect("it can be saved");
        let again = again.to_json();
        let pairs = again.bytes().zip(kept.bytes());
        let (same, all) = (pairs.take_while(|(a, b)| a == b).count(), kept.len());
        assert!(same == all, "it is saved otherwise at {}", &kept[same..all.min(same + 80)]);
    }
    Some(())
}

#[test]
fn a_damaged_save_is_refused_or_can_be_played() {
    let mut frozen = Vec::new();
    for name in PLAYED {
        let mut run = kept(name);
        run.orders.truncate(run.orders.len() * 2 / 3);
        let world = run.world(name);
        let good: Value = serde_json::from_str(&world.to_json()).expect("saves are JSON");
        let mut played = 0;
        for file in 0..FILES {
            let mut rng = Rng::stream(u64::from(file), &[78]);
            let mut bad = good.clone();
            let wrong: Vec<String> =
                (0..=rng.below(3)).map(|_| spoil(&mut bad, &mut rng)).collect();
            let content = Arc::clone(&world.content);
            match catch_unwind(AssertUnwindSafe(|| play(content, &bad.to_string()))) {
                Ok(answer) => played += u32::from(answer.is_some()),
                Err(_) => frozen.push(format!("{name} {file}: {}", wrong.join(", "))),
            }
        }
        println!("{name}: {played} of {FILES} damaged files can still be played");
        assert!(played > 0 && played < FILES, "both ends are tried");
    }
    assert!(frozen.is_empty(), "{} files stop the day:\n{}", frozen.len(), frozen.join("\n"));
}
