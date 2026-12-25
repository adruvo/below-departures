//! Who plays the runs when they are recorded: the solver bot, alone or with restless fingers that
//! build, sell, turn rules round and change their mind while the airport is open.

use prover::bot::{self, Mind};
use sim::bag::BagKind;
use sim::grid::{Cell, Dir};
use sim::part::{Config, PartKind, PartSpec};
use sim::replay::Logged;
use sim::rng::Rng;
use sim::rule::{Condition, Rule, Status, TravelClass};
use sim::world::{Time, World};
use sim::{Command, share::Shared};

use crate::run::{Run, Start, content};

pub struct Played {
    pub name: &'static str,
    airport: &'static str,
    how: How,
}

enum How {
    /// To the goal, and so many days further.
    Career {
        after: u32,
    },
    /// So many days with an order every few seconds.
    Restless {
        days: u32,
    },
    Schedule {
        date: u32,
    },
    /// A day in the airport somebody has after so many days.
    Guest {
        days: u32,
    },
}

const SEED: u64 = 1;
/// No goal takes longer.
const LONGEST: u32 = 24;
/// Ticks between two orders of restless fingers.
const PAUSE: u32 = 61;

const fn career(name: &'static str, airport: &'static str) -> Played {
    Played { name, airport, how: How::Career { after: 1 } }
}

const fn restless(name: &'static str, airport: &'static str) -> Played {
    Played { name, airport, how: How::Restless { days: 4 } }
}

const fn schedule(name: &'static str, airport: &'static str, date: u32) -> Played {
    Played { name, airport, how: How::Schedule { date } }
}

pub const PLAYED: [Played; 23] = [
    // The longest first: they decide how long all of it takes.
    career("career_meridian", "meridian"),
    career("career_dune_gate", "dune_gate"),
    career("career_costa_mirage", "costa_mirage"),
    career("career_fogmoor", "fogmoor"),
    career("career_aurora_north", "aurora_north"),
    career("career_old_harbour", "old_harbour"),
    career("career_alpine_halt", "alpine_halt"),
    Played { name: "career_puddleton", airport: "puddleton", how: How::Career { after: 5 } },
    restless("restless_meridian", "meridian"),
    restless("restless_dune_gate", "dune_gate"),
    restless("restless_aurora_north", "aurora_north"),
    restless("restless_old_harbour", "old_harbour"),
    restless("restless_fogmoor", "fogmoor"),
    restless("restless_puddleton", "puddleton"),
    schedule("schedule_puddleton", "puddleton", 20_832),
    schedule("schedule_alpine_halt", "alpine_halt", 20_833),
    schedule("schedule_costa_mirage", "costa_mirage", 20_834),
    schedule("schedule_old_harbour", "old_harbour", 20_835),
    schedule("schedule_fogmoor", "fogmoor", 20_836),
    schedule("schedule_dune_gate", "dune_gate", 20_837),
    schedule("schedule_aurora_north", "aurora_north", 20_838),
    schedule("schedule_meridian", "meridian", 20_839),
    Played { name: "guest_alpine_halt", airport: "alpine_halt", how: How::Guest { days: 6 } },
];

impl Played {
    pub fn play(&self) -> Run {
        let career = Start::Career { airport: self.airport.into(), seed: SEED };
        match self.how {
            How::Career { after } => play_career(career, after),
            How::Restless { days } => play_restless(career, days),
            How::Schedule { date } => {
                let start = Start::Schedule { airport: self.airport.into(), date };
                play_days(start, 1, bot::run_day)
            }
            How::Guest { days } => {
                let mut host = World::new(content(self.airport), SEED);
                for _ in 0..days {
                    bot::prepare(&mut host, None, Mind::Open);
                    bot::run_day(&mut host);
                }
                let shared: Shared = host.share();
                let start = Start::Guest { code: shared.encode(), seed: SEED };
                let mut world = start.world();
                bot::run_day(&mut world);
                Run { start, orders: world.replay().commands }
            }
        }
    }
}

/// The orders of a whole run. A world only knows those since its last morning.
#[derive(Default)]
struct Notes(Vec<Logged>);

impl Notes {
    /// Before a morning, and in the end.
    fn take(&mut self, world: &World) {
        // The first morning forgets nothing.
        if world.books.day > 1 {
            self.0.extend(world.replay().commands);
        }
    }
}

/// Signs up for the endless airport when the goal is reached.
fn play_career(start: Start, after: u32) -> Run {
    let mut world = start.world();
    let mut notes = Notes::default();
    let mut left = after;
    for _ in 0..LONGEST {
        if world.books.finished {
            if left == 0 {
                break;
            }
            left -= 1;
            // Refused on the second evening: it is open for good already.
            let _ = world.apply(Command::StayOpen);
        }
        bot::prepare(&mut world, None, Mind::Open);
        notes.take(&world);
        bot::run_day(&mut world);
    }
    notes.take(&world);
    Run { start, orders: notes.0 }
}

fn play_days(start: Start, days: u32, mut day: impl FnMut(&mut World)) -> Run {
    let mut world = start.world();
    let mut notes = Notes::default();
    for _ in 0..days {
        bot::prepare(&mut world, None, Mind::Open);
        notes.take(&world);
        day(&mut world);
    }
    notes.take(&world);
    Run { start, orders: notes.0 }
}

fn play_restless(start: Start, days: u32) -> Run {
    let mut rng = Rng::stream(SEED, &[77]);
    play_days(start, days, |world| {
        world.apply(Command::OpenDay).expect("it is night");
        while world.time == Time::Day {
            let until = world.clock + 1 + rng.below(PAUSE);
            world.run_until(until);
            // Most of it is refused, as with anybody who clicks everywhere.
            let _ = world.apply(whim(world, &mut rng));
        }
    })
}

fn whim(world: &World, rng: &mut Rng) -> Command {
    let built: Vec<&PartSpec> = world
        .layout
        .sorted_ids()
        .into_iter()
        .map(|id| &world.layout.part(id).spec)
        .filter(|spec| !spec.kind.is_fixed())
        .collect();
    let (width, height) = world.layout.size();
    let mut below = |bound: usize| rng.below(bound as u32) as usize;
    let anywhere = Cell::new(below(width as usize) as i16, below(height as usize) as i16);
    let some = built.get(below(built.len().max(1))).copied();
    let flights = world.flights.list.len();
    match (below(10), some) {
        (0, Some(spec)) => Command::Edit { remove: vec![spec.cell], place: Vec::new() },
        (1, _) => {
            let dir = Dir::from_index(below(4));
            let line = (0..4).scan(anywhere, |cell, _| {
                let here = *cell;
                *cell = cell.step(dir);
                Some(PartSpec::new(PartKind::Belt, here, dir))
            });
            Command::Edit { remove: Vec::new(), place: line.collect() }
        }
        (2, Some(spec)) => {
            let place = PartSpec::new(PartKind::FastBelt, spec.cell, spec.dir);
            Command::Edit { remove: Vec::new(), place: vec![place] }
        }
        (3 | 4, Some(_)) => {
            let ruled: Vec<&&PartSpec> = built.iter().filter(|spec| spec.kind.has_rule()).collect();
            let cell = ruled.get(below(ruled.len().max(1))).map_or(anywhere, |spec| spec.cell);
            let rule = Rule {
                condition: condition(world, &mut below),
                except: below(4) == 0,
                ..Rule::default()
            };
            Command::Configure { cell, config: Config::Rule(rule) }
        }
        (5, _) => {
            let stand = below(world.content.airport.stands.len()) as u8;
            Command::MoveFlight { flight: below(flights) as u8, stand }
        }
        (6, _) => Command::Redo,
        // Without this the machine would be gone at noon.
        _ => Command::Undo,
    }
}

fn condition(world: &World, below: &mut impl FnMut(usize) -> usize) -> Condition {
    let flights = &world.content.airport.flights;
    let mut some = below(flights.len());
    let flight = some as u8;
    some = below(7);
    match some {
        0 => Rule::flights(vec![flight, below(flights.len()) as u8]).condition,
        1 => Rule::gates(vec![below(world.content.airport.stands.len()) as u8]).condition,
        2 => Condition::Airline { airline: flights[usize::from(flight)].airline.clone() },
        3 => Condition::Class { class: TravelClass::Priority },
        4 => Condition::Kind { kind: BagKind::ALL[below(BagKind::ALL.len())] },
        5 => Condition::Status { status: [Status::Early, Status::Late][below(2)] },
        _ => Condition::TimeLeft { seconds: 10 + below(60) as u32 },
    }
}
