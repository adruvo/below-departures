//! Every newer part on real days: where it is the best answer and where it is a mistake. The hall is
//! the one of the recorded career on that night, from somebody who saved money on it.

mod boxes;
mod foil;
mod full_ahead;
mod hold_bar;
mod north;
mod rebooking;
mod roads;
mod tower_order;
mod upstairs;

use prover::{evening, orders};
use sim::Command;
use sim::part::{PartKind, PartSpec};
use sim::world::World;

/// The same machine with one class of belts replaced by a slower one.
fn slower(world: &World, from: PartKind, to: PartKind) -> World {
    let of_kind = world.layout.iter().filter(|(_, part)| part.spec.kind == from);
    let place: Vec<PartSpec> =
        of_kind.map(|(_, part)| PartSpec { kind: to, ..part.spec.clone() }).collect();
    let mut world = world.clone();
    world.apply(Command::Edit { remove: Vec::new(), place }).expect("belts can be replaced");
    world
}

/// The night before a day, with money enough for what is tried.
fn night(airport: &str, day: u32) -> World {
    let mut world = evening::before(airport, day);
    world.books.money += 100_000;
    world
}

fn changed(world: &World, text: &str) -> World {
    let mut world = world.clone();
    orders::follow(&mut world, text).expect("it can be built");
    world
}

/// Bags that got to their planes.
fn delivered(world: &World) -> u32 {
    evening::play(world).1.delivered
}
