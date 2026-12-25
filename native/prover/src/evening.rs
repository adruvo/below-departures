//! Evenings of the recorded careers, to try a machine on a real day: the airport as the bot left it,
//! with the contracts, the money and the board of that night.

use std::path::Path;
use std::sync::Arc;

use miniz_oxide::inflate::decompress_to_vec;
use serde::Deserialize;
use sim::Command;
use sim::arrival::Novelty;
use sim::books::works::{Gives, WorkDef};
use sim::content::Content;
use sim::part::PartKind;
use sim::replay::Logged;
use sim::world::World;

use crate::bot;

#[derive(Deserialize)]
struct Kept {
    orders: Vec<Logged>,
}

pub fn content(airport: &str) -> Content {
    let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../content");
    let read = |path: &str| std::fs::read_to_string(root.join(path)).expect("content files exist");
    Content::read(airport, read).expect("content is valid")
}

/// The night before `day` in the recorded career of an airport, everything built and not yet opened.
pub fn before(airport: &str, day: u32) -> World {
    replayed(airport, day, |_| true)
}

/// The same night for somebody who signed and bought what the bot did and built nothing for it yet:
/// yesterday's machine has to do today's flights.
pub fn unprepared(airport: &str, day: u32) -> World {
    replayed(airport, day, |order| {
        !matches!(order, Command::Edit { .. } | Command::Configure { .. })
    })
}

/// Plays the career up to the night before `day`. Of that night only the orders in `keeps` count.
fn replayed(airport: &str, day: u32, keeps: impl Fn(&Command) -> bool) -> World {
    let folder = Path::new(env!("CARGO_MANIFEST_DIR")).join("tests/recorded/runs");
    let bytes = std::fs::read(folder.join(format!("career_{airport}.run"))).expect("it is kept");
    let text = decompress_to_vec(&bytes).expect("it was packed");
    let Kept { orders } = serde_json::from_slice(&text).expect("it is a run");
    let mut world = World::new(Arc::new(content(airport)), 1);
    for Logged { clock, command } in orders {
        while world.clock < clock {
            world.step();
        }
        let is_that_night = world.books.day == day;
        if is_that_night && command == Command::OpenDay {
            break;
        }
        if !is_that_night || keeps(&command) {
            world.apply(command).expect("it was fine then");
        }
    }
    assert_eq!(world.books.day, day, "the career of {airport} was shorter");
    world.drain_events();
    world.drain_motions();
    world
}

/// The same night in a game that sells this part already. For parts that are not in the airport files yet.
pub fn selling(mut world: World, kind: PartKind) -> World {
    let content = Arc::make_mut(&mut world.content);
    content.airport.arrives.insert(Novelty::Part(kind), 1);
    world
}

/// The same night with the rebooking counter upstairs.
pub fn with_counter(mut world: World) -> World {
    let id = "rebooking".to_owned();
    let content = Arc::make_mut(&mut world.content);
    if content.work(&id).is_none() {
        let gives = Gives::Rebooking;
        content.airport.works.push(WorkDef {
            id: id.clone(),
            cost: 0,
            after: None,
            choice: None,
            gives,
        });
    }
    world.books.works.push(id);
    world
}

/// What a day was like, in the numbers somebody compares two machines by.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Outcome {
    pub delivered: u32,
    pub planned: u32,
    /// Contracts on target.
    pub met: usize,
    /// In the till in the evening, with what the machine is worth, compared with the night before.
    pub profit: i64,
    /// What the parts cost.
    pub worth: i64,
    pub energy: u32,
    pub tiles: u32,
}

/// Lets a day go by and says what came of it.
pub fn play(world: &World) -> (World, Outcome) {
    let mut world = world.clone();
    let (before, tiles) = (world.books.money, world.tiles());
    let cost = |kind| i64::from(world.content.part(kind).cost);
    let worth = world.layout.iter().map(|(_, part)| cost(part.spec.kind)).sum();
    bot::run_day(&mut world);
    let report = world.report().expect("the day is over");
    let outcome = Outcome {
        delivered: report.delivered,
        planned: report.planned,
        met: report.contracts.iter().filter(|contract| contract.met).count(),
        profit: i64::from(world.books.money) - i64::from(before),
        worth,
        energy: report.energy,
        tiles,
    };
    (world, outcome)
}
