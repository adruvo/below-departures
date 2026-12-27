//! One recorded run: how it began and every order that was given, with its tick.

use std::path::Path;
use std::sync::Arc;

use miniz_oxide::deflate::compress_to_vec;
use miniz_oxide::inflate::decompress_to_vec;
use serde::{Deserialize, Serialize};
use sim::content::Content;
use sim::replay::Logged;
use sim::share::Shared;
use sim::world::{Time, World};

use crate::digest::Digest;

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Start {
    Career { airport: String, seed: u64 },
    Schedule { airport: String, date: u32 },
    Guest { code: String, seed: u64 },
}

#[derive(Clone, Debug, Serialize, Deserialize)]
pub struct Run {
    pub start: Start,
    pub orders: Vec<Logged>,
}

pub fn file(path: &str) -> String {
    let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../content");
    std::fs::read_to_string(root.join(path)).expect("content files exist")
}

pub fn content(airport: &str) -> Arc<Content> {
    Arc::new(Content::read(airport, file).expect("content is valid"))
}

impl Start {
    pub fn world(&self) -> World {
        match self {
            Start::Career { airport, seed } => World::new(content(airport), *seed),
            Start::Schedule { airport, date } => World::daily(&content(airport), *date),
            Start::Guest { code, seed } => {
                let shared = Shared::decode(code).expect("the code is whole");
                let content = content(shared.airport());
                World::visit(content, shared, *seed).expect("the airport can be visited")
            }
        }
    }
}

impl Run {
    pub fn pack(&self) -> Vec<u8> {
        compress_to_vec(&serde_json::to_vec(self).expect("runs hold plain data"), 9)
    }

    pub fn unpack(bytes: &[u8]) -> Option<Self> {
        serde_json::from_slice(&decompress_to_vec(bytes).ok()?).ok()
    }

    /// Plays it again and gives a line for every day.
    pub fn days(&self, name: &str) -> Vec<String> {
        let mut days = Vec::new();
        let mut digest = Digest::default();
        let mut world = self.play(name, &mut digest, &mut days);
        while world.time == Time::Day {
            step(&mut world, &mut digest, name, &mut days);
        }
        days
    }

    /// The airport on the evening after every day.
    pub fn evenings(&self, name: &str, mut look: impl FnMut(&World)) {
        let mut world = self.start.world();
        let mut seen = |world: &mut World| {
            world.step();
            if world.time == Time::Night {
                look(world);
            }
        };
        for order in &self.orders {
            while world.clock < order.clock && world.time == Time::Day {
                seen(&mut world);
            }
            assert_eq!(world.apply(order.command.clone()), Ok(()), "{name}");
        }
        while world.time == Time::Day {
            seen(&mut world);
        }
    }

    /// The airport right after the last order.
    pub fn world(&self, name: &str) -> World {
        self.play(name, &mut Digest::default(), &mut Vec::new())
    }

    fn play(&self, name: &str, digest: &mut Digest, days: &mut Vec<String>) -> World {
        let mut world = self.start.world();
        for order in &self.orders {
            while world.clock < order.clock && world.time == Time::Day {
                step(&mut world, digest, name, days);
            }
            assert_eq!(world.clock, order.clock, "{name}: the day was over before {order:?}");
            let answer = world.apply(order.command.clone());
            assert_eq!(answer, Ok(()), "{name}, day {}: {:?}", world.books.day, order.command);
        }
        world
    }
}

fn step(world: &mut World, digest: &mut Digest, name: &str, days: &mut Vec<String>) {
    let tick = world.clock;
    world.step();
    digest.watch(world, tick);
    if world.time == Time::Night {
        digest.close(world);
        days.push(digest.line(name, world));
    }
}
