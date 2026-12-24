//! Plays an airport from the first morning to its goal: signs contracts, spends stamps, buys
//! land, draws a plan, tries it on a copy of the day and keeps the best one.

use std::sync::Arc;

use sim::Command;
use sim::books::works::{Gives, WorkDef};
use sim::content::Content;
use sim::flight::Flight;
use sim::part::{PartKind, PartSpec};
use sim::report::Report;
use sim::world::{Time, World};

use crate::comb::{self, Style};
use crate::grand;
use crate::machine::{self, Idea};
use crate::screened;

/// What a player has in mind when they build.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Mind {
    /// Whatever works best.
    Open,
    /// Only one kind of machine, for the whole career.
    Only(Idea),
}

/// Unlocks in the order the bot likes them.
const FAVOURITES: [PartKind; 6] = [
    PartKind::FastBelt,
    PartKind::Store,
    PartKind::Tower,
    PartKind::ExpressBelt,
    PartKind::Splitter,
    PartKind::SorterTrack,
];

/// What stays in the till when a building work is paid.
const RESERVE: u32 = 4_000;
/// Contracts that bring in money while the bot waits for the one it was told to win.
const FEW: usize = 3;

/// The contract the bot is told to win.
#[derive(Clone, Copy, Debug)]
pub struct Aim<'a> {
    pub contract: &'a str,
    /// Keep room for it, or grow with everything else first. Neither suits every contract: some
    /// need the free belts, others the money.
    pub keeps_room: bool,
}

/// What a run looked like from the outside.
#[derive(Clone, Debug)]
pub struct Career {
    pub world: World,
    pub reports: Vec<Report>,
    /// Ticks the airport was open, all days together.
    pub open_ticks: u32,
}

/// Plays `days` days, or until the goal is reached. With an `aim` it goes on until that
/// contract was signed and judged once.
pub fn play(content: Arc<Content>, seed: u64, aim: Option<Aim>, mind: Mind, days: u32) -> Career {
    play_from(World::new(content, seed), aim, mind, days)
}

/// The same from a world that somebody prepared.
pub fn play_from(mut world: World, aim: Option<Aim>, mind: Mind, days: u32) -> Career {
    let mut reports = Vec::new();
    for _ in 0..days {
        prepare(&mut world, aim, mind);
        run_day(&mut world);
        reports.extend(world.report().cloned());
        let aim_done = aim.is_none_or(|aim| world.books.has_signed(aim.contract));
        if world.books.finished && aim_done {
            break;
        }
    }
    let open_ticks = world.clock;
    Career { world, reports, open_ticks }
}

/// Goes on for `days` more, as somebody does who wants the medals too.
pub fn play_on(career: &mut Career, mind: Mind, days: u32) {
    for _ in 0..days {
        prepare(&mut career.world, None, mind);
        run_day(&mut career.world);
        career.reports.extend(career.world.report().cloned());
    }
    career.open_ticks = career.world.clock;
}

pub fn run_day(world: &mut World) {
    if world.apply(Command::OpenDay).is_err() {
        return;
    }
    while world.time == Time::Day {
        tend(world);
        world.step();
        world.drain_events();
        world.drain_motions();
    }
}

/// What the bot does while the airport is open: it gives a smoking belt a new motor.
pub fn tend(world: &mut World) {
    let smoking = world.failing().filter_map(|(cell, ..)| world.layout.part_at(cell));
    let place: Vec<_> = smoking.map(|part| part.spec.clone()).collect();
    let is_fine = place.is_empty();
    let mended = is_fine || world.apply(Command::Edit { remove: Vec::new(), place }).is_ok();
    debug_assert!(mended);
}

/// A whole night: spends stamps, signs what the airport can carry, buys land and builds.
pub fn prepare(world: &mut World, aim: Option<Aim>, mind: Mind) {
    spend_stamps(world);
    let mut best = world.clone();
    let mut most = prepare_for(&mut best, None, mind).len();
    let mut offers = world.books.offers.clone();
    let is_aim = |offer: &str| aim.is_some_and(|aim| aim.contract == offer);
    offers.sort_by_key(|offer| !is_aim(offer));
    let waits = aim.is_some_and(|aim| aim.keeps_room && !world.books.has_signed(aim.contract));
    if waits && world.books.signed.len() >= FEW {
        offers.retain(|offer| is_aim(offer));
    }
    for offer in offers {
        let mut trial = world.clone();
        let met = prepare_for(&mut trial, Some(offer.clone()), mind);
        // An aim is worth another contract, as long as it is on target itself.
        let comes_true = is_aim(&offer) && met.contains(&offer);
        if met.len() > most || comes_true {
            let is_enough = comes_true || met.len() == trial.books.signed.len();
            (best, most) = (trial, met.len());
            if is_enough {
                break;
            }
        }
    }
    *world = best;
    if let Some(aim) = aim {
        build_towards(world, aim.contract);
    }
    spend_rest(world, mind, most);
}

/// The day tomorrow would be with each contract on offer, for whoever wants to know what a machine
/// cannot do.
pub fn dreams(world: &World, mind: Mind) -> Vec<(String, Report)> {
    let dream = |offer: &String| {
        let mut trial = world.clone();
        prepare_for(&mut trial, Some(offer.clone()), mind);
        run_day(&mut trial);
        Some((offer.clone(), trial.report()?.clone()))
    };
    world.books.offers.iter().filter_map(dream).collect()
}

/// Pays the building works a contract waits for, the first ones first, and keeps some money for belts.
fn build_towards(world: &mut World, contract: &str) {
    let content = Arc::clone(&world.content);
    let mut next = content.contract(contract).and_then(|contract| contract.needs.clone());
    let mut stages = Vec::new();
    while let Some(work) = next.as_deref().and_then(|id| content.work(id)) {
        next = work.after.clone();
        stages.push(work);
    }
    for work in stages.into_iter().rev() {
        let command = Command::Build { work: work.id.clone() };
        if work.cost + RESERVE <= world.books.money && world.check(&command).is_ok() {
            let built = world.apply(command);
            debug_assert_eq!(built, Ok(()));
        }
    }
}

/// Money that is not needed tomorrow buys what helps to run the airport, unless the bot has no plan
/// for it: `most` contracts are on target without it. A landmark comes when the till could still pay
/// for all of those.
fn spend_rest(world: &mut World, mind: Mind, most: usize) {
    let content = Arc::clone(&world.content);
    let is_useful =
        |gives: &Gives| !matches!(gives, Gives::Wing { .. } | Gives::Look | Gives::Livery { .. });
    let (useful, others): (Vec<_>, Vec<_>) =
        content.airport.works.iter().partition(|work| is_useful(&work.gives));
    let landmarks = others.into_iter().filter(|work| work.gives == Gives::Look);
    // After the goal there is nothing left to save for.
    let caution = if world.books.finished { 1 } else { 2 };
    for work in &useful {
        let command = Command::Build { work: work.id.clone() };
        if work.cost * caution > world.books.money || world.check(&command).is_err() {
            continue;
        }
        let mut trial = world.clone();
        let built = trial.apply(command);
        debug_assert_eq!(built, Ok(()));
        if build_best(&mut trial, mind).len() >= most {
            *world = trial;
        }
    }
    // Of works that exclude each other only one is ever paid for.
    let is_open = |id: &str| !world.has_work(id) && world.chosen_instead(id).is_none();
    let missing = useful.iter().enumerate().filter(|(index, work)| {
        let is_rival = |other: &&&WorkDef| other.choice.is_some() && other.choice == work.choice;
        is_open(&work.id) && useful[..*index].iter().find(is_rival).is_none()
    });
    let saved: u32 = missing.map(|(_, work)| work.cost).sum();
    for work in landmarks {
        let command = Command::Build { work: work.id.clone() };
        let rest = if caution > 1 { work.cost.max(saved) } else { 0 };
        if work.cost + rest <= world.books.money && world.check(&command).is_ok() {
            let built = world.apply(command);
            debug_assert_eq!(built, Ok(()));
        }
    }
}

/// Signs `offer`, buys land, builds, and says which contracts will be on target.
fn prepare_for(world: &mut World, offer: Option<String>, mind: Mind) -> Vec<String> {
    if let Some(contract) = offer {
        let signed = world.apply(Command::SignContract { contract });
        debug_assert_eq!(signed, Ok(()));
    }
    prepare_ground(world);
    build_best(world, mind)
}

fn spend_stamps(world: &mut World) {
    while world.books.stamps > 0 {
        let choices = world.books.choices(&world.content, world.seed);
        let rank = |group: &usize| {
            let parts = &world.content.airport.unlocks[*group].parts;
            FAVOURITES.iter().position(|part| parts.contains(part)).unwrap_or(FAVOURITES.len())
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
    // Piers are bought when a flight leaves from there.
    let is_whole = world.content.airport.piers.is_empty();
    if is_whole && world.books.parts.contains(&PartKind::SorterTrack) {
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

/// Sends the flights that leave from `stand` at the time of `flight` to their own gate, or to any
/// other one.
fn make_way(world: &mut World, flight: u8, stand: u8) {
    let in_way = |(other, there): &(u8, &Flight)| {
        *other != flight && there.stand == stand && !world.flights.fits_beside(flight, *other)
    };
    let others: Vec<u8> = world.flights.active().filter(in_way).map(|(id, _)| id).collect();
    for other in others {
        let home = world.content.airport.flights[usize::from(other)].stand;
        let all = 0..world.content.airport.stands.len() as u8;
        let _ =
            [home].into_iter().chain(all).filter(|goal| *goal != stand).find(|goal| {
                world.apply(Command::MoveFlight { flight: other, stand: *goal }).is_ok()
            });
    }
}

/// Buys the land below the stands of the timetable and sends their flights home. Whoever has no land
/// there yet leaves from where the airport put them.
fn reach_stands(world: &mut World) {
    let content = Arc::clone(&world.content);
    let flights: Vec<u8> = world.flights.active().map(|(id, _)| id).collect();
    // Whoever stands at the gate of somebody else goes out of the way first, so it takes some rounds.
    for flight in flights.repeat(4) {
        let home = content.airport.flights[usize::from(flight)].stand;
        if world.flights.get(flight).stand == home {
            continue;
        }
        let opening = &content.airport.stands[usize::from(home)];
        let below = opening.cell.step(opening.dir.back());
        let parcel = content.airport.parcels.iter().position(|parcel| parcel.area.contains(below));
        if let Some(parcel) = parcel.filter(|_| !world.layout.is_usable(below)) {
            // Too dear today: the flight stays where it is.
            let _ = world.apply(Command::BuyParcel { parcel });
        }
        make_way(world, flight, home);
        // Somebody who cannot go anywhere else stays, and so does this one.
        let _ = world.apply(Command::MoveFlight { flight, stand: home });
    }
}

/// Builds the plan that keeps the most contracts on target tomorrow, and says which.
pub fn build_best(world: &mut World, mind: Mind) -> Vec<String> {
    let mut best: Option<(u32, Vec<String>, Vec<PartSpec>)> = None;
    for place in plans(world, mind) {
        let mut trial = world.clone();
        if trial.apply(rebuild(&trial, place.clone())).is_err() {
            continue;
        }
        run_day(&mut trial);
        let Some(report) = trial.report() else { continue };
        let on_target = report.contracts.iter().filter(|contract| contract.met);
        let met: Vec<String> = on_target.map(|contract| contract.contract.clone()).collect();
        let is_better = best.as_ref().is_none_or(|(delivered, before, _)| {
            (met.len(), report.delivered) > (before.len(), *delivered)
        });
        if is_better {
            let is_flawless =
                met.len() == report.contracts.len() && report.delivered == report.planned;
            best = Some((report.delivered, met, place));
            if is_flawless {
                break;
            }
        }
    }
    let Some((_, met, place)) = best else { return Vec::new() };
    let built = world.apply(rebuild(world, place));
    debug_assert_eq!(built, Ok(()));
    met
}

/// All plans that come into question, each of them once. Of equally good ones the first is taken.
fn plans(world: &World, mind: Mind) -> Vec<Vec<PartSpec>> {
    named_plans(world, mind).into_iter().map(|(_, place)| place).collect()
}

/// The same with the idea behind each of them.
pub fn named_plans(world: &World, mind: Mind) -> Vec<(Idea, Vec<PartSpec>)> {
    let ideas: Vec<Idea> = match mind {
        Mind::Open => Idea::ALL.into_iter().map(|(_, idea)| idea).collect(),
        // Until their parts are unlocked its friends get along like everybody else.
        Mind::Only(idea) if !idea.has_all(world) => idea.instead(),
        Mind::Only(idea) => vec![idea],
    };
    let styles = styles(world);
    let grand = styles.iter().map(|style| (Idea::Loop, grand::draw(world, *style)));
    let grand = grand.filter(|(idea, _)| ideas.contains(idea));
    let plain = styles.iter().map(|style| (Idea::Comb, plan(world, *style)));
    let plain = plain.filter(|(idea, _)| ideas.contains(idea));
    let whole = ideas
        .iter()
        .flat_map(|idea| machine::plans(world, *idea).into_iter().map(move |place| (*idea, place)));
    let mut plans: Vec<(Idea, Vec<PartSpec>)> = Vec::new();
    for (idea, place) in grand.chain(plain).chain(whole) {
        // Styles differ on paper only while there are few bags.
        if !place.is_empty() && plans.iter().all(|(_, known)| *known != place) {
            plans.push((idea, place));
        }
    }
    plans
}

fn styles(world: &World) -> Vec<Style> {
    let has = |part: &PartKind| world.books.parts.contains(part);
    let belts = [PartKind::Belt, PartKind::FastBelt, PartKind::ExpressBelt];
    let deepest = comb::deepest(world);
    let mut styles = Vec::new();
    for main in belts.into_iter().filter(has) {
        let plain = Style { main, branch: main, racks: false, depth: 1, split: false };
        let mut shapes = vec![plain];
        if has(&PartKind::Store) {
            shapes.push(Style { racks: true, ..plain });
            if deepest > 1 {
                shapes.push(Style { racks: true, depth: deepest, ..plain });
            }
        }
        if deepest > 1 {
            // Room for a main belt more goes with room for deep fans.
            shapes.extend(shapes.clone().into_iter().map(|style| Style { split: true, ..style }));
        }
        styles.extend(shapes);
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
