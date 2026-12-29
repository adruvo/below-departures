//! Evenings of the recorded careers, to try a machine on a real day: the airport as the bot left it,
//! with the contracts, the money and the board of that night.

use std::path::Path;
use std::sync::Arc;

use miniz_oxide::inflate::decompress_to_vec;
use serde::Deserialize;
use sim::Command;
use sim::books::works::{Gives, WorkDef};
use sim::content::Content;
use sim::content::index::Index;
use sim::replay::Logged;
use sim::upstairs::{Offer, Piece};
use sim::world::World;

use crate::bot;

#[derive(Deserialize)]
struct Kept {
    orders: Vec<Logged>,
}

fn file(path: &str) -> String {
    let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../content");
    std::fs::read_to_string(root.join(path)).expect("content files exist")
}

pub fn content(airport: &str) -> Content {
    Content::read(airport, file).expect("content is valid")
}

/// Every airport, in the order of a career. The names live as long as the program that asks.
pub fn everywhere() -> Vec<&'static str> {
    let index = Index::read(&file("index.json")).expect("the index is valid");
    index.airports.into_iter().map(|entry| &*entry.id.leak()).collect()
}

/// Those that are played by evenings.
pub fn airports() -> Vec<&'static str> {
    everywhere().into_iter().filter(|id| content(id).calendar.is_some()).collect()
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

/// The same night with room for something in front of the desks.
pub fn with_upstairs(mut world: World) -> World {
    let offers = Piece::ALL.map(|piece| (piece, Offer { cost: 0, with: None }));
    Arc::make_mut(&mut world.content).airport.upstairs = offers.into();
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
            given: None,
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
