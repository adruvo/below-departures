//! One board and what a machine on it comes to.

use std::path::Path;
use std::sync::Arc;

use sim::Command;
use sim::command::CommandError;
use sim::content::Content;
use sim::part::PartSpec;
use sim::report::Report;
use sim::scenario::BOARD;
use sim::wish::{self, WishReport};
use sim::world::{Time, World};

use crate::orders;

/// A machine with the gates of the flights that were sent elsewhere.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Machine {
    pub parts: Vec<PartSpec>,
    pub gates: Vec<(u8, u8)>,
}

/// Price, room and ticks to the last bag, less is better in each.
pub type Numbers = [u32; 3];

/// Ticks between two looks at the losses.
const GLANCE: u32 = 20;

/// What came of a day.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Outcome {
    pub numbers: Numbers,
    /// Bags in their planes, of all.
    pub bags: (u32, u32),
    /// How far a wish is from being fulfilled, in thousandths. Only says which of two is closer.
    pub off: u32,
    pub is_solved: bool,
}

pub struct Table {
    /// Before anybody has touched it.
    pub empty: World,
}

impl Table {
    /// `root` is the folder `content`.
    pub fn read(root: &Path, id: &str) -> Result<Self, String> {
        let read = |path: &str| std::fs::read_to_string(root.join(path)).unwrap_or_default();
        let content = Content::read_board(id, read)?;
        let empty = World::played(&content, BOARD, 0).ok_or("no scenario")?;
        Ok(Self { empty })
    }

    pub fn content(&self) -> &Arc<Content> {
        &self.empty.content
    }

    /// The board with a machine on it, before it opens.
    pub fn with(&self, machine: &Machine) -> Result<World, CommandError> {
        let mut world = self.empty.clone();
        world.lay_machine(machine.parts.clone(), &machine.gates)?;
        Ok(world)
    }

    /// A machine out of what a player would do, see [`orders`].
    pub fn follow(&self, text: &str) -> Result<Machine, String> {
        let mut world = self.empty.clone();
        orders::follow(&mut world, text).map_err(|(line, error)| format!("{line}: {error:?}"))?;
        Ok(machine_of(&world))
    }

    pub fn play(&self, machine: &Machine) -> Result<Outcome, CommandError> {
        let mut world = self.with(machine)?;
        world.apply(Command::OpenDay)?;
        world.run_until(u32::MAX);
        Ok(outcome(&world))
    }

    /// The same for whoever only wants to know about machines that solve the board: `None` as soon as a bag is
    /// lost.
    pub fn play_well(&self, machine: &Machine) -> Option<Outcome> {
        let mut world = self.with(machine).ok()?;
        world.apply(Command::OpenDay).ok()?;
        while world.time == Time::Day {
            world.run_until(world.clock + GLANCE);
            if !world.books.today.losses.is_empty() {
                return None;
            }
        }
        Some(outcome(&world)).filter(|outcome| outcome.is_solved)
    }

    /// Price and room of a machine nobody has built yet.
    pub fn size_of(&self, machine: &Machine) -> [u32; 2] {
        let price = machine.parts.iter().map(|part| self.content().part(part.kind).cost).sum();
        [price, machine.parts.iter().map(|part| part.cells().count() as u32).sum()]
    }
}

pub fn machine_of(world: &World) -> Machine {
    let parts = world.layout.iter().map(|(_, part)| part.spec.clone());
    let mut parts: Vec<PartSpec> = parts.filter(|spec| !spec.kind.is_fixed()).collect();
    parts.sort_by_key(|spec| (spec.cell.y, spec.cell.x));
    let flights = world.flights.list.iter().zip(&world.content.airport.flights);
    let moved = flights.enumerate().filter(|(_, (flight, def))| flight.stand != def.stand);
    let gates = moved.map(|(id, (flight, _))| (id as u8, flight.stand)).collect();
    Machine { parts, gates }
}

/// Of a board in its evening.
pub fn outcome(world: &World) -> Outcome {
    debug_assert_eq!(world.time, Time::Night);
    let report = world.report();
    let (delivered, planned, last) =
        report.map_or((0, 0, 0), |report| (report.delivered, report.planned, report.last));
    let (price, room) = world.machine_size();
    Outcome {
        numbers: [price, room, last],
        bags: (delivered, planned),
        off: report.map_or(0, off),
        is_solved: world.scores().is_some(),
    }
}

fn off(report: &Report) -> u32 {
    let wishes = report.contracts.iter().filter_map(|contract| contract.wish);
    let of_one = |WishReport { outcome, kept, of, first }: WishReport| match outcome {
        wish::Outcome::Kept => 0,
        _ if kept != of => kept.abs_diff(of) * 1000 / kept.max(of),
        _ => first.map_or(0, |breach| breach.count * 10).min(1000),
    };
    wishes.map(of_one).sum()
}

/// Machines somebody has thought of, written as orders of a player ([`orders`]). A line `# name` begins one.
pub fn ideas_in(text: &str) -> Vec<(String, String)> {
    let mut ideas: Vec<(String, String)> = Vec::new();
    for line in text.lines() {
        if let Some(name) = line.strip_prefix("# ") {
            ideas.push((name.to_owned(), String::new()));
        } else if let Some((_, orders)) = ideas.last_mut() {
            orders.push_str(line);
            orders.push('\n');
        }
    }
    ideas
}
