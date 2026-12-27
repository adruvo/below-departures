//! What an answer on the telephone and a call to somebody on shift are worth: the same day goes on once for
//! every way to decide, and the evenings are compared.

use sim::Command;
use sim::grid::Cell;
use sim::incident::{Incident, Target};
use sim::units::seconds;
use sim::world::{Time, World};
use std::collections::BTreeMap;
use std::sync::Arc;

use crate::bot;

/// Seconds between two moments at which somebody could be called.
const STEP: u32 = 20;
/// The places that hold up most are worth a try.
const PLACES: usize = 5;

/// How a day went after one way to decide.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Way {
    /// The answer, or the person who was called.
    pub choice: String,
    pub money: i64,
    pub delivered: u32,
    /// When, and to where. Nothing for an answer.
    pub call: Option<(u32, Cell)>,
}

fn go_on(world: &mut World) {
    while world.time == Time::Day {
        step(world);
    }
}

fn step(world: &mut World) {
    bot::tend(world);
    world.step();
    world.drain_events();
    world.drain_motions();
}

fn finish(mut world: World, choice: &str, call: Option<(u32, Cell)>) -> Way {
    go_on(&mut world);
    let delivered = world.report().map_or(0, |report| report.delivered);
    Way { choice: choice.into(), money: i64::from(world.books.money), delivered, call }
}

/// The same evening with so many percent of the bags: a machine that is just big enough, or a little too small.
pub fn with_bags(night: &World, percent: u32) -> World {
    let mut content = (*night.content).clone();
    for flight in &mut content.airport.flights {
        flight.bags = flight.bags * percent / 100;
    }
    World::from_json(Arc::new(content), &night.to_json()).expect("the same airport")
}

/// Every answer to a call that rings at a second of this day, none when it found no quiet moment. `night` is
/// the night before, with everything built.
pub fn answers(night: &World, call: &str, at: u32) -> Vec<Way> {
    let mut world = night.clone();
    let def = world.content.incident(call).expect("it is a call");
    let asks = def.asks.clone().expect("somebody asks");
    let long = seconds(asks.rings.expect("it rings").seconds);
    world.incidents.retain(|one| one.rings.is_none());
    let rings = Some((seconds(at), seconds(at) + long));
    world.incidents.push(Incident { id: call.into(), rings, ..Incident::default() });
    if world.apply(Command::OpenDay).is_err() {
        return Vec::new();
    }
    while world.time == Time::Day && world.question(call).is_none() {
        step(&mut world);
    }
    if world.time != Time::Day {
        return Vec::new();
    }
    let answer = |choice: &sim::incident::Choice| {
        let mut world = world.clone();
        let order = Command::Decide {
            incident: call.into(),
            choice: choice.id.clone(),
            on: Target::default(),
        };
        world.apply(order).ok()?;
        Some(finish(world, &choice.id, None))
    };
    asks.choices.iter().filter_map(answer).collect()
}

/// The best that each of these people can do for this day, and the day without a call as the first one.
pub fn calls(night: &World, people: &[&str]) -> Vec<Way> {
    let mut world = night.clone();
    let mut best = Vec::new();
    world.books.shift = Some(people.iter().map(|id| (*id).to_owned()).collect());
    if let Some(shift) = &mut Arc::make_mut(&mut world.content).airport.shift {
        shift.seats = people.len();
        for one in &mut shift.people {
            one.since = sim::incident::When::default();
        }
    }
    if world.apply(Command::OpenDay).is_err() {
        return best;
    }
    best.push(finish(world.clone(), "", None));
    let mut found: Vec<Option<Way>> = vec![None; people.len()];
    let mut at = 0;
    while world.time == Time::Day {
        if world.flights.now >= at {
            at += seconds(STEP);
            for (id, found) in people.iter().zip(&mut found) {
                let laden = laden(&world, id);
                for cell in places(&mut world).into_iter().chain(laden) {
                    if let Some(way) = called(&world, id, cell)
                        && found.as_ref().is_none_or(|best| way.money > best.money)
                    {
                        *found = Some(way);
                    }
                }
            }
        }
        step(&mut world);
    }
    best.extend(found.into_iter().flatten());
    best
}

/// Where a player would look: the longest queues, every gate, every hall.
fn places(world: &mut World) -> Vec<Cell> {
    let mut places: Vec<Cell> =
        world.holdups_now().iter().take(PLACES).map(|damage| damage.why.place).collect();
    let airport = &world.content.airport;
    places.extend(airport.stands.iter().chain(&airport.sources).map(|opening| opening.cell));
    places
}

/// The belts with the most bags in reach for somebody who carries, one for every flight.
fn laden(world: &World, id: &str) -> Vec<Cell> {
    let mut most = BTreeMap::<u8, (u32, Cell)>::new();
    for (_, part) in world.layout.iter() {
        let cell = part.spec.cell;
        let Some(pointed) = world.pointed(id, cell) else { continue };
        let Some(flight) = pointed.helps.filter(|_| pointed.bags > 0) else { continue };
        let best = most.entry(flight).or_insert((0, cell));
        if pointed.bags > best.0 {
            *best = (pointed.bags, cell);
        }
    }
    most.into_values().map(|(_, cell)| cell).collect()
}

fn called(world: &World, id: &str, cell: Cell) -> Option<Way> {
    let on = world.pointed(id, cell)?.on;
    let mut world = world.clone();
    let now = world.flights.now;
    world.apply(Command::Decide { incident: id.into(), choice: "go".into(), on }).ok()?;
    Some(finish(world, id, Some((now, cell))))
}
