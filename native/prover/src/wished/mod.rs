//! Machines for wishes. A plan that brings every bag to its plane has not led one of them past a window;
//! here the bot learns the machine each wish asks for, in more than one way.
//!
//! The flights that wish for something get ways of their own beside the machine of everybody else: a sign
//! behind their hall leads their bags away, and [`line`] looks for room on the [`floor`] for the pieces they
//! go through ([`block`]). Which pieces those are is a [`Recipe`] of the [`cookbook`]. Whether it worked is for the day to say.

use std::sync::Arc;

use sim::Command;
use sim::content::Content;
use sim::grid::Area;
use sim::part::{PartKind, PartSpec};
use sim::wish::{Outcome, Wish, WishReport};
use sim::world::World;

use crate::bot::{self, Mind};
use crate::drafts;
use crate::machine::Idea;

mod block;
mod boxes;
mod case;
mod clock;
mod company;
mod cookbook;
mod floor;
mod ground;
mod kept;
mod line;
mod recipe;
mod street;

pub use case::{Case, Company, Share};
pub use kept::Kept;

use ground::Strip;
use recipe::Recipe;

/// What came of a day for the contract with the wish.
#[derive(Clone, Copy, Debug)]
pub struct Trial {
    /// The contract is on target.
    pub met: bool,
    pub wish: WishReport,
    /// Other contracts on target, of how many.
    pub others: (usize, usize),
}

impl Trial {
    pub fn is_kept(&self) -> bool {
        self.met && self.wish.outcome == Outcome::Kept
    }
}

/// An evening on which somebody wishes for something.
#[derive(Clone, Debug)]
pub struct Evening {
    pub world: World,
    contract: String,
    flights: Vec<u8>,
    wish: Wish,
}

/// A machine that did what was wished.
#[derive(Clone, Debug)]
pub struct Found {
    /// What kind of machine it is.
    pub name: &'static str,
    /// Each flight with its gate.
    pub gates: Vec<(u8, u8)>,
    pub place: Vec<PartSpec>,
    pub trial: Trial,
}

/// A world and the machine of the others in it.
struct Ground {
    world: World,
    strip: Strip,
    others: Vec<PartSpec>,
}

/// Machines of the others that are tried below the ways of the wishful, and gates for those.
const BASES: usize = 4;
const GATES: usize = 2;
const SKIPS: usize = 3;

impl Evening {
    /// Tomorrow at an airport where everything of `content` is signed and `contract` wishes for something.
    /// So many stamps have been earned until then, and every seed is somebody who took other parts for them.
    pub fn new(mut content: Content, contract: &str, seed: u64, stamps: u32) -> Option<Self> {
        content.airport.built.retain(|part| part.kind.is_fixed());
        let known = content.contract(contract)?;
        let wish = known.wish.clone()?;
        let flights = known.flights.iter().filter_map(|code| content.flight_id(code)).collect();
        let mut world = World::new(Arc::new(content), seed);
        world.books.stamps = stamps;
        shop(&mut world);
        bot::prepare_ground(&mut world);
        Some(Self { world, contract: contract.to_owned(), flights, wish })
    }

    /// Tonight, with the money and the parts there are. `None` when `contract` wishes for nothing.
    pub fn tonight(world: &World, contract: &str) -> Option<Self> {
        let known = world.content.contract(contract)?;
        let wish = known.wish.clone()?;
        let flights = known.flights.iter().filter_map(|id| world.content.flight_id(id)).collect();
        Some(Self { world: world.clone(), contract: contract.to_owned(), flights, wish })
    }

    /// The day on `place`, `None` when nobody can build that.
    pub fn play(&self, place: Vec<PartSpec>) -> Option<Trial> {
        self.play_in(self.world.clone(), place)
    }

    /// The day on `place` when the flights leave from these gates.
    pub fn play_at(&self, gates: &[(u8, u8)], place: Vec<PartSpec>) -> Option<Trial> {
        let mut world = self.world.clone();
        follow_gates(&mut world, gates).then(|| self.play_in(world, place))?
    }

    fn play_in(&self, mut world: World, place: Vec<PartSpec>) -> Option<Trial> {
        world.apply(bot::rebuild(&world, place)).ok()?;
        bot::run_day(&mut world);
        let report = world.report()?;
        let mine = report.contracts.iter().find(|line| line.contract == self.contract)?;
        let others = report.contracts.iter().filter(|line| line.contract != self.contract);
        let met = others.clone().filter(|line| line.met).count();
        Some(Trial { met: mine.met, wish: mine.wish?, others: (met, others.count()) })
    }

    /// The days of everybody who builds without having heard of the wish.
    pub fn reference(&self) -> Vec<(Idea, Vec<PartSpec>, Trial)> {
        let plans = drafts::all(&self.world, Mind::Open).into_iter();
        let played = plans.map(|(idea, place)| (idea, self.play(place.clone()), place));
        played.filter_map(|(idea, trial, place)| Some((idea, place, trial?))).collect()
    }

    /// Machines that fulfil the wish, one of each kind: the whole machines of the bot, planned with the
    /// wish in mind as far as that is a matter of leaving something out and then without, then the ways it has learned
    /// for the wishful alone. It stops when it has `enough`.
    pub fn machines(&self, enough: usize) -> Vec<Found> {
        let mut found: Vec<Found> = Vec::new();
        let thought = drafts::all(&self.without(), Mind::Open);
        for (idea, place) in thought.into_iter().chain(drafts::all(&self.world, Mind::Open)) {
            let known = Idea::ALL.into_iter().find(|(_, known)| *known == idea);
            let is_store = |part: &PartSpec| matches!(part.kind, PartKind::Store | PartKind::Tower);
            let name = match known.map_or("", |(name, _)| name) {
                "comb" if !place.iter().any(is_store) => "comb of belts alone",
                name => name,
            };
            if found.len() == enough {
                return found;
            }
            if found.iter().any(|known| known.name == name) {
                continue;
            }
            let trial = self.play(place.clone()).filter(Trial::is_kept);
            let gates = gates_of(&self.world);
            found.extend(trial.map(|trial| Found { name, gates, place, trial }));
        }
        for recipe in cookbook::recipes(&self.world, &self.wish, &self.flights) {
            if found.len() < enough {
                let new = if recipe.street.is_empty() {
                    self.build(&recipe)
                } else {
                    self.build_street(&recipe)
                };
                // On one floor there is no lift, and two recipes are the same machine.
                found.extend(new.filter(|new| found.iter().all(|old| old.place != new.place)));
            }
        }
        found
    }

    /// The world without what the wish forbids: no fast belts, no racks, no ground where the sheep go.
    fn without(&self) -> World {
        use PartKind::{CartEnd, CartStart, ExpressBelt, FastBelt, Store, Tower};
        let mut world = self.world.clone();
        match &self.wish {
            Wish::Walk {} | Wish::Thrifty { .. } => world
                .books
                .parts
                .retain(|part| ![FastBelt, ExpressBelt, CartStart, CartEnd].contains(part)),
            Wish::Dim { .. } => world.books.parts.retain(|part| *part != ExpressBelt),
            Wish::NeverStill { .. } | Wish::Lap {} => {
                world.books.parts.retain(|part| ![Store, Tower].contains(part));
            }
            Wish::OffLimits { .. } | Wish::Unseen {} => {
                let mut content = (*world.content).clone();
                let glass = content.airport.glass.iter().map(|cell| (cell.x, cell.y, 1, 1).into());
                let closed: Vec<Area> = match &self.wish {
                    Wish::OffLimits { strip } => vec![*strip],
                    _ => glass.collect(),
                };
                content.airport.solid.extend(closed);
                let mut there = World::new(Arc::new(content), world.seed);
                there.books = world.books.clone();
                bot::prepare_ground(&mut there);
                world = there;
            }
            _ => {}
        }
        world
    }

    fn build(&self, recipe: &Recipe) -> Option<Found> {
        for ground in self.grounds() {
            let shared = |hall: usize| {
                let mut flights = ground.world.flights.active();
                flights.any(|(id, flight)| {
                    let is_other = !self.flights.contains(&id);
                    is_other && flight.arrivals.iter().any(|bag| usize::from(bag.source) == hall)
                })
            };
            let mut has_room = true;
            for skip in 0..SKIPS {
                // Where nothing fits in the best place nothing fits in the others.
                if !std::mem::take(&mut has_room) {
                    break;
                }
                for (left, late) in [(false, false), (true, false), (false, true), (true, true)] {
                    let taste = line::Taste { skip, left, late };
                    let others = (ground.strip, &ground.others[..]);
                    let Some(place) = line::draw(&ground.world, others, recipe, &shared, taste)
                    else {
                        continue;
                    };
                    has_room = true;
                    let Some(trial) = self.play_in(ground.world.clone(), place.clone()) else {
                        continue;
                    };
                    if trial.is_kept() {
                        let gates = gates_of(&ground.world);
                        return Some(Found { name: recipe.name, gates, place, trial });
                    }
                }
            }
        }
        None
    }

    /// One way for everybody and a street past the gates.
    fn build_street(&self, recipe: &Recipe) -> Option<Found> {
        (0..SKIPS).find_map(|skip| {
            let taste = line::Taste { skip, ..Default::default() };
            let plans = street::draw(&self.world, &recipe.street, taste).into_iter();
            let mut played = plans.map(|place| (self.play(place.clone()), place));
            played.find_map(|(trial, place)| {
                let trial = trial.filter(Trial::is_kept)?;
                let gates = gates_of(&self.world);
                Some(Found { name: recipe.name, gates, place, trial })
            })
        })
    }

    fn hall_of(&self, flight: u8) -> usize {
        usize::from(self.world.flights.get(flight).source)
    }

    /// Worlds in which the wishful have gates of their own, each with a machine for all others.
    fn grounds(&self) -> Vec<Ground> {
        let mut content = (*self.world.content).clone();
        content.airport.signed.retain(|id| *id != self.contract);
        let mine: Vec<usize> = self.flights.iter().map(|flight| self.hall_of(*flight)).collect();
        let others = self.world.flights.active().filter(|(id, _)| !self.flights.contains(id));
        let theirs: Vec<usize> = others.map(|(_, flight)| usize::from(flight.source)).collect();
        let shared = mine.iter().filter(|hall| theirs.contains(hall));
        let strip = Strip::before(shared.map(|hall| &self.world.content.airport.sources[*hall]));
        strip.cut(&mut content);
        let mut quiet = World::new(Arc::new(content), self.world.seed);
        quiet.books.parts = self.world.books.parts.clone();
        quiet.books.groups = self.world.books.groups.clone();
        bot::prepare_ground(&mut quiet);
        let mut bases: Vec<(usize, Vec<PartSpec>)> = Vec::new();
        for (_, place) in drafts::all(&quiet, Mind::Open) {
            let mut world = quiet.clone();
            if world.apply(bot::rebuild(&world, place.clone())).is_ok() {
                bot::run_day(&mut world);
                let lines = world.report().map(|report| report.contracts.iter());
                bases.push((lines.map_or(0, |lines| lines.filter(|line| line.met).count()), place));
            }
        }
        bases.sort_by_key(|(met, place)| (std::cmp::Reverse(*met), place.len()));
        if bases.is_empty() {
            bases.push((0, Vec::new()));
        }
        bases.truncate(BASES);
        let worlds = (0..GATES).filter_map(|skip| self.with_gates(&quiet, skip));
        let ground = |world: World| {
            let all = bases.iter().map(move |(_, others)| (world.clone(), others.clone()));
            all.map(|(world, others)| Ground { world, strip, others })
        };
        worlds.flat_map(ground).collect()
    }

    /// Everybody else leaves from where their machine takes them, the wishful from gates nobody uses, if
    /// there are any.
    fn with_gates(&self, quiet: &World, skip: usize) -> Option<World> {
        let mut world = self.world.clone();
        let stands = 0..world.content.airport.stands.len() as u8;
        let taken: Vec<u8> = quiet.flights.active().map(|(_, flight)| flight.stand).collect();
        let mut free: Vec<u8> = stands.clone().filter(|stand| !taken.contains(stand)).collect();
        let mut used = Vec::new();
        for flight in &self.flights {
            let home = i32::from(world.content.airport.flights[usize::from(*flight)].stand);
            free.sort_by_key(|stand| (i32::from(*stand) - home).abs());
            // Two that wait for their doors at one gate would stand in each other's way.
            let mut rest: Vec<u8> = stands.clone().filter(|stand| !free.contains(stand)).collect();
            rest.sort_by_key(|stand| (used.contains(stand), (i32::from(*stand) - home).abs()));
            let order: Vec<u8> = free.iter().chain(&rest).copied().skip(skip).collect();
            let move_to = |world: &mut World, stand: u8| {
                world.flights.get(*flight).stand == stand
                    || world.apply(Command::MoveFlight { flight: *flight, stand }).is_ok()
            };
            let stand = order.into_iter().find(|stand| move_to(&mut world, *stand))?;
            free.retain(|other| *other != stand);
            used.push(stand);
        }
        follow_gates(&mut world, &gates_of(quiet)).then_some(world)
    }
}

fn gates_of(world: &World) -> Vec<(u8, u8)> {
    world.flights.active().map(|(id, flight)| (id, flight.stand)).collect()
}

/// These flights leave from these gates. Says whether that worked for all.
fn follow_gates(world: &mut World, gates: &[(u8, u8)]) -> bool {
    // Whoever stood in the way has gone after the first round.
    for _ in 0..2 {
        for (flight, stand) in gates {
            let _ = world.apply(Command::MoveFlight { flight: *flight, stand: *stand });
        }
    }
    gates.iter().all(|(flight, stand)| world.flights.get(*flight).stand == *stand)
}

/// Nobody knows which of the parts on offer a player has taken by then.
fn shop(world: &mut World) {
    while world.books.stamps > 0 {
        let choices = world.books.choices(&world.content, world.seed);
        let turn = world.seed as usize + world.books.groups.len();
        let group = choices.get(turn % choices.len().max(1)).copied();
        if group.is_none_or(|group| world.apply(Command::Unlock { group }).is_err()) {
            break;
        }
    }
}
