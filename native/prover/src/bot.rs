//! Plays an airport from the first morning to its goal: signs contracts, spends stamps, buys
//! land, draws a plan, tries it on a copy of the day and keeps the best one.

use std::sync::Arc;

use sim::Command;
use sim::content::Content;
use sim::part::{PartKind, PartSpec};
use sim::report::Report;
use sim::world::{Time, World};

use crate::comb::{self, Style};
use crate::grand;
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
        prepare(&mut world, wish);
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

/// A whole night: spends stamps, signs what the airport can carry, buys land and builds.
pub fn prepare(world: &mut World, wish: Option<&str>) {
    spend_stamps(world);
    let mut best = world.clone();
    let mut most = prepare_for(&mut best, None);
    let mut offers = world.books.offers.clone();
    offers.sort_by_key(|offer| Some(offer.as_str()) != wish);
    for offer in offers {
        let mut trial = world.clone();
        let is_wish = wish == Some(offer.as_str());
        let met = prepare_for(&mut trial, Some(offer));
        if met > most || (is_wish && met == most) {
            let is_enough = met == trial.books.signed.len();
            (best, most) = (trial, met);
            if is_enough {
                break;
            }
        }
    }
    *world = best;
}

/// Signs `offer`, buys land, builds, and says how many contracts will be on target.
fn prepare_for(world: &mut World, offer: Option<String>) -> usize {
    if let Some(contract) = offer {
        let signed = world.apply(Command::SignContract { contract });
        debug_assert_eq!(signed, Ok(()));
    }
    prepare_ground(world);
    build_best(world)
}

fn spend_stamps(world: &mut World) {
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
}

/// Buys land and moves flights so that every gate of tomorrow can be reached.
pub fn prepare_ground(world: &mut World) {
    reach_halls(world);
    reach_stands(world);
    if world.books.parts.contains(&PartKind::SorterTrack) {
        buy_all_land(world);
    }
}

/// A sorter loop needs room.
fn buy_all_land(world: &mut World) {
    for parcel in 0..world.content.airport.parcels.len() {
        // What is owned or too dear stays as it is.
        let command = Command::BuyParcel { parcel };
        if world.check(&command).is_ok() {
            let bought = world.apply(command);
            debug_assert_eq!(bought, Ok(()));
        }
    }
}

/// Buys the land in front of every check-in hall that is used tomorrow.
fn reach_halls(world: &mut World) {
    let content = Arc::clone(&world.content);
    for (hall, opening) in content.airport.sources.iter().enumerate() {
        let used = world.flights.active().any(|(_, flight)| usize::from(flight.source) == hall);
        let cell = opening.cell.step(opening.dir);
        let parcel = content.airport.parcels.iter().position(|parcel| parcel.area.contains(cell));
        if let Some(parcel) = parcel.filter(|_| used && !world.layout.is_usable(cell)) {
            // Too dear today: its bags stay upstairs and the flight is lost.
            let _ = world.apply(Command::BuyParcel { parcel });
        }
    }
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

/// Builds the plan that keeps the most contracts on target tomorrow, and says how many.
pub fn build_best(world: &mut World) -> usize {
    let mut best: Option<((usize, u32), Vec<PartSpec>)> = None;
    for place in plans(world) {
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
    let Some(((met, _), place)) = best else { return 0 };
    let built = world.apply(rebuild(world, place));
    debug_assert_eq!(built, Ok(()));
    met
}

/// All plans that come into question. Of equally good ones the first is taken.
fn plans(world: &World) -> Vec<Vec<PartSpec>> {
    let styles = styles(world);
    let grand = styles.iter().map(|style| grand::draw(world, *style));
    let plain = styles.iter().map(|style| plan(world, *style));
    grand.filter(|place| !place.is_empty()).chain(plain).collect()
}

fn styles(world: &World) -> Vec<Style> {
    let has = |part: &PartKind| world.books.parts.contains(part);
    let belts = [PartKind::Belt, PartKind::FastBelt, PartKind::ExpressBelt];
    let mut styles = Vec::new();
    for main in belts.into_iter().filter(has) {
        for racks in [false, true] {
            if !racks || has(&PartKind::Store) {
                styles.push(Style { main, branch: main, racks });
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
