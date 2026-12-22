//! Plays an airport from the first morning to its goal: signs contracts, spends stamps, buys
//! land, draws a plan, tries it on a copy of the day and keeps the best one.

use std::sync::Arc;

use sim::Command;
use sim::content::Content;
use sim::part::{PartKind, PartSpec};
use sim::report::Report;
use sim::world::{Time, World};

use crate::comb::{self, Style};
use crate::screened;

/// Unlocks in the order the bot likes them.
const WISHES: [PartKind; 5] = [
    PartKind::FastBelt,
    PartKind::Store,
    PartKind::ExpressBelt,
    PartKind::Splitter,
    PartKind::SorterTrack,
];

/// What a run looked like from the outside.
#[derive(Clone, Debug)]
pub struct Career {
    pub world: World,
    pub reports: Vec<Report>,
    /// Ticks the airport was open, all days together.
    pub open_ticks: u32,
}

/// Plays `days` days, or until the goal is reached. With a `wish` it goes on until that
/// contract was signed and judged once.
pub fn play(content: Arc<Content>, seed: u64, wish: Option<&str>, days: u32) -> Career {
    let mut world = World::new(content, seed);
    let mut reports = Vec::new();
    for _ in 0..days {
        spend_night(&mut world, wish);
        build_best(&mut world);
        run_day(&mut world);
        reports.extend(world.report().cloned());
        let wish_done = wish.is_none_or(|wish| world.books.has_signed(wish));
        if world.books.finished && wish_done {
            break;
        }
    }
    let open_ticks = world.clock;
    Career { world, reports, open_ticks }
}

pub fn run_day(world: &mut World) {
    if world.apply(Command::OpenDay).is_err() {
        return;
    }
    while world.time == Time::Day {
        world.step();
        world.drain_events();
        world.drain_motions();
    }
}

/// Signs, unlocks and buys what it can.
pub fn spend_night(world: &mut World, wish: Option<&str>) {
    while world.books.stamps > 0 {
        let choices = world.books.choices(&world.content, world.seed);
        let rank = |group: &usize| {
            let parts = &world.content.airport.unlocks[*group];
            WISHES.iter().position(|part| parts.contains(part)).unwrap_or(WISHES.len())
        };
        let Some(group) = choices.into_iter().min_by_key(rank) else { break };
        if world.apply(Command::Unlock { group }).is_err() {
            break;
        }
    }
    let offers = &world.books.offers;
    let wanted = offers.iter().find(|offer| Some(offer.as_str()) == wish).or(offers.first());
    if let Some(contract) = wanted.cloned() {
        let signed = world.apply(Command::SignContract { contract });
        debug_assert_eq!(signed, Ok(()));
    }
    reach_stands(world);
}

/// Buys the land below every stand that is used tomorrow, or moves the flight to a stand
/// that can be reached.
fn reach_stands(world: &mut World) {
    let content = Arc::clone(&world.content);
    let stands = &content.airport.stands;
    let reachable = |world: &World, stand: usize| {
        world.layout.is_usable(stands[stand].cell.step(stands[stand].dir.back()))
    };
    let flights: Vec<(u8, u8)> =
        world.flights.active().map(|(id, flight)| (id, flight.stand)).collect();
    for (flight, stand) in flights {
        let below = stands[stand as usize].cell.step(stands[stand as usize].dir.back());
        if reachable(world, stand as usize) {
            continue;
        }
        let parcel = content.airport.parcels.iter().position(|parcel| parcel.area.contains(below));
        let bought =
            parcel.is_some_and(|parcel| world.apply(Command::BuyParcel { parcel }).is_ok());
        if !bought {
            let command = |stand: usize| Command::MoveFlight { flight, stand: stand as u8 };
            let free = (0..stands.len())
                .find(|stand| reachable(world, *stand) && world.check(&command(*stand)).is_ok());
            if let Some(stand) = free {
                let moved = world.apply(command(stand));
                debug_assert_eq!(moved, Ok(()));
            }
        }
    }
}

/// Builds the plan that keeps the most contracts on target tomorrow.
pub fn build_best(world: &mut World) {
    let mut best: Option<((usize, u32), Vec<PartSpec>)> = None;
    for style in styles(world) {
        let place = plan(world, style);
        let mut trial = world.clone();
        if trial.apply(rebuild(&trial, place.clone())).is_err() {
            continue;
        }
        run_day(&mut trial);
        let Some(report) = trial.report() else { continue };
        let met = report.contracts.iter().filter(|contract| contract.met).count();
        let score = (met, report.delivered);
        if best.as_ref().is_none_or(|(top, _)| score > *top) {
            best = Some((score, place));
        }
    }
    if let Some((_, place)) = best {
        let built = world.apply(rebuild(world, place));
        debug_assert_eq!(built, Ok(()));
    }
}

fn styles(world: &World) -> Vec<Style> {
    let has = |part: PartKind| world.books.parts.contains(&part);
    let mut styles = Vec::new();
    for belt in [PartKind::Belt, PartKind::FastBelt, PartKind::ExpressBelt] {
        for stores in [false, true] {
            if has(belt) && (!stores || has(PartKind::Store)) {
                styles.push(Style { belt, stores });
            }
        }
    }
    styles
}

/// The reference plan for the flights of tomorrow.
pub fn plan(world: &World, style: Style) -> Vec<PartSpec> {
    if world.content.airport.security {
        screened::draw(world, style)
    } else {
        comb::draw(world, style)
    }
}

/// Clears the floor and builds `place`.
pub fn rebuild(world: &World, place: Vec<PartSpec>) -> Command {
    let parts = world.layout.iter().map(|(_, part)| &part.spec);
    let remove = parts.filter(|spec| !spec.kind.is_fixed()).map(|spec| spec.cell).collect();
    Command::Edit { remove, place }
}
