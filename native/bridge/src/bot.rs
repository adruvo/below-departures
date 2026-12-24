//! The solver bot and the stress machine, for tools and tests. The game that is sold has neither: this is only built
//! with the feature `tools`, see `addons/simulation/simulation.gdextension`.

use godot::prelude::*;
use prover::bot::{self, Aim, Mind};
use prover::stress;
use serde::Serialize;
use sim::Command;

use crate::SimWorld;
use crate::convert::to_dictionary;

/// What it would do on the ground: land, gates, and the machine on it.
#[derive(Serialize)]
struct Plan {
    parcels: Vec<usize>,
    stands: Vec<(u8, u8)>,
    machine: Command,
}

/// What it would do with the pages of the night. No contract means "not tonight".
#[derive(Serialize)]
struct Night {
    contracts: Vec<String>,
    unlocks: Vec<usize>,
    works: Vec<String>,
}

#[derive(GodotClass)]
#[class(no_init, base = Object)]
struct SolverBot;

#[godot_api]
impl SolverBot {
    /// Signs, unlocks and builds for the coming day.
    #[func]
    fn prepare(mut sim: Gd<SimWorld>) {
        bot::prepare(sim.bind_mut().world_mut(), None, Mind::Open);
    }

    /// What it would sign and build tonight, and the unlock groups it would take. An `aim` is a
    /// contract it works towards, "" for none.
    #[func]
    fn night(sim: Gd<SimWorld>, #[opt(default = "")] aim: GString) -> VarDictionary {
        let sim = sim.bind();
        let world = sim.world();
        let mut trial = world.clone();
        let contract = aim.to_string();
        let aim = Some(Aim { contract: &contract, keeps_room: false });
        bot::prepare(&mut trial, aim.filter(|_| !contract.is_empty()), Mind::Open);
        let signed = trial.books.signed.iter().map(|signed| signed.contract.clone());
        let contracts = signed.filter(|contract| !world.books.has_signed(contract)).collect();
        let unlocks = trial.books.groups[world.books.groups.len()..].to_vec();
        let works = trial.books.works[world.books.works.len()..].to_vec();
        to_dictionary(&Night { contracts, unlocks, works })
    }

    /// Its plan for the coming day: `parcels` to buy, `stands` as pairs of flight and
    /// gate, then an edit command under `machine`.
    #[func]
    fn plan(sim: Gd<SimWorld>) -> VarDictionary {
        let sim = sim.bind();
        let world = sim.world();
        let mut trial = world.clone();
        bot::prepare_ground(&mut trial);
        let land = trial.layout.owned_parcels().iter().zip(world.layout.owned_parcels());
        let bought = land.enumerate().filter(|(_, (after, before))| **after && !**before);
        let parcels: Vec<usize> = bought.map(|(parcel, _)| parcel).collect();
        let flights = trial.flights.active();
        let moved = flights.filter(|(id, flight)| world.flights.get(*id).stand != flight.stand);
        let stands: Vec<(u8, u8)> = moved.map(|(id, flight)| (id, flight.stand)).collect();
        bot::build_best(&mut trial, Mind::Open);
        let specs = trial.layout.iter().map(|(_, part)| part.spec.clone());
        let place = specs.filter(|spec| !spec.kind.is_fixed()).collect();
        let machine = bot::rebuild(world, place);
        to_dictionary(&Plan { parcels, stands, machine })
    }

    /// The machine of the performance budget instead of an airport. For the bench tool. Returns
    /// the size of its floor.
    #[func]
    fn begin_stress(mut sim: Gd<SimWorld>, blocks: i64) -> Vector2i {
        let mut sim = sim.bind_mut();
        let content = sim.content.clone().expect("call read_content first");
        let world = stress::world(&content, blocks as i16, None).expect("the stress machine fits");
        let (width, height) = world.layout.size();
        sim.world = Some(world);
        Vector2i::new(i32::from(width), i32::from(height))
    }
}
