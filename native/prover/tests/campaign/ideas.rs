//! No machine wins everywhere: the promises of docs/depth.md.

use std::thread;

use prover::bot::{self, Mind};
use prover::calendar::{self, Day};
use prover::copy;
use prover::machine::Idea;
use sim::content::Content;
use sim::report::Report;
use sim::world::World;

use crate::content;

/// An airport, the ideas that win it and those that do not.
struct Puzzle {
    airport: &'static str,
    days: u32,
    seeds: &'static [u64],
    win: &'static [Idea],
    lose: &'static [Idea],
}

/// The six airports from the third on. "Comb" is what wins the first two.
const PUZZLES: [Puzzle; 6] = [
    Puzzle {
        airport: "costa_mirage",
        days: 14,
        seeds: &[1, 2],
        win: &[Idea::Trunk, Idea::Loop],
        lose: &[Idea::Comb],
    },
    Puzzle {
        airport: "old_harbour",
        days: 14,
        seeds: &[1, 2],
        win: &[Idea::Trunk, Idea::Loft],
        lose: &[Idea::Comb, Idea::Loop],
    },
    Puzzle {
        airport: "fogmoor",
        days: 14,
        seeds: &[1, 2],
        win: &[Idea::Loop, Idea::Hold],
        lose: &[Idea::Comb, Idea::Trunk],
    },
    Puzzle {
        airport: "dune_gate",
        days: 14,
        seeds: &[1, 2],
        win: &[Idea::Carts, Idea::Isles],
        lose: &[Idea::Comb, Idea::Trunk, Idea::Loop, Idea::Hold],
    },
    Puzzle {
        airport: "aurora_north",
        days: 14,
        seeds: &[1, 2],
        win: &[Idea::Shifts, Idea::Carts],
        // A trunk without bars gets there late, after dark evenings, in half of the careers: neither an answer nor lost.
        lose: &[Idea::Comb, Idea::Loop, Idea::Hold, Idea::Isles],
    },
    Puzzle {
        airport: "meridian",
        days: 14,
        seeds: &[1, 2],
        win: &[Idea::Doors, Idea::Hours],
        lose: &[
            Idea::Comb,
            Idea::Trunk,
            Idea::Loop,
            Idea::Hold,
            Idea::Carts,
            Idea::Isles,
            Idea::Shifts,
        ],
    },
];

/// The day of the finale that sends nobody home: percent of its bags.
const GREAT: u32 = 90;
/// Whoever has not reached the goal of a calendar by then has built the wrong machine.
const IN_TIME: usize = 10;
const FINALES: [&str; 6] = [
    "everybody_at_sunset",
    "the_last_aria",
    "thickest_fog",
    "khamsin",
    "sun_comes_back",
    "four_quarters",
];

/// A career that starts with this work of the building as a present.
fn with(mut world: World, gift: Option<&str>) -> World {
    world.books.works.extend(gift.map(str::to_owned));
    world
}

/// How a career went. Where evenings are dealt from a calendar an idea may be neither: it reaches the goal, late.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum End {
    Won,
    Late,
    Lost,
}

/// Plays one career. An idea has lost a calendar when the crowd of the finale is too much for it at the first try and
/// it does not reach the goal in time.
fn end_of(puzzle: &Puzzle, seed: u64, idea: Idea, gift: Option<&str>) -> (World, End, String) {
    let airport = content(puzzle.airport);
    let days = puzzle.days as usize;
    let (world, end, told) = if airport.calendar.is_some() {
        let start = with(World::career(airport, seed), gift);
        let career = calendar::play_from(start, 0, Mind::Only(idea), days);
        let is_finale = |day: &&Day| day.card.as_deref().is_some_and(|it| FINALES.contains(&it));
        let finale = career
            .days
            .iter()
            .find(is_finale)
            .map_or(0, |day| day.report.delivered * 100 / day.report.planned.max(1));
        let told = format!("day {}, {finale}% at the finale", career.days.len());
        let is_in_time = career.days.len() <= IN_TIME || finale >= GREAT;
        let end = match career.is_won {
            true if is_in_time => End::Won,
            true => End::Late,
            false => End::Lost,
        };
        (career.world, end, told)
    } else {
        let start = with(World::new(airport, seed), gift);
        let career = bot::play_from(start, None, Mind::Only(idea), puzzle.days);
        let told = format!("day {}", career.reports.len());
        let end = if career.world.books.finished { End::Won } else { End::Lost };
        (career.world, end, told)
    };
    let (books, last) = (&world.books, world.report());
    let last = last.map(|report| [report.on_time, report.compact, report.energy]);
    let line = format!(
        "{} seed {seed} with {idea:?}: {told}, {end:?}, {} contracts, medals {:?} for {last:?}",
        puzzle.airport,
        books.signed.len(),
        books.medals,
    );
    (world, end, line)
}

/// How one career ended.
struct Outcome {
    line: String,
    is_as_promised: bool,
    finished: bool,
    medals: [u8; 3],
}

/// Plays all careers of an airport next to each other.
fn outcomes(puzzle: &Puzzle) -> Vec<Outcome> {
    let ideas = puzzle.win.iter().map(|idea| (*idea, true));
    let ideas = ideas.chain(puzzle.lose.iter().map(|idea| (*idea, false)));
    thread::scope(|scope| {
        let careers: Vec<_> = ideas
            .flat_map(|(idea, wins)| puzzle.seeds.iter().map(move |seed| (idea, wins, *seed)))
            .map(|(idea, wins, seed)| {
                scope.spawn(move || {
                    let (world, end, line) = end_of(puzzle, seed, idea, None);
                    println!("{line}");
                    Outcome {
                        line,
                        is_as_promised: end != if wins { End::Lost } else { End::Won },
                        finished: end != End::Lost,
                        medals: world.books.medals,
                    }
                })
            })
            .collect();
        careers.into_iter().map(|career| career.join().expect("the bot plays on")).collect()
    })
}

fn keeps_its_promise(airport: &str) {
    let puzzle = PUZZLES.iter().find(|puzzle| puzzle.airport == airport).expect("a known one");
    let outcomes = outcomes(puzzle);
    let broken = outcomes.iter().filter(|outcome| !outcome.is_as_promised);
    let surprises: Vec<&String> = broken.map(|outcome| &outcome.line).collect();
    assert!(surprises.is_empty(), "{surprises:#?}");
    // Every medal is in reach, and nobody who only wins has them all in gold.
    let winners: Vec<&Outcome> = outcomes.iter().filter(|outcome| outcome.finished).collect();
    for (index, medal) in ["on time", "compact", "energy"].into_iter().enumerate() {
        let best = winners.iter().map(|outcome| outcome.medals[index]).max();
        assert!(best >= Some(1), "{airport}: no machine gets the medal for {medal}");
    }
    let sated = winners.iter().find(|outcome| outcome.medals == [3; 3]);
    assert!(sated.is_none(), "{:?} leaves nothing to do", sated.map(|outcome| &outcome.line));
}

#[test]
fn costa_mirage_is_a_stomach() {
    keeps_its_promise("costa_mirage");
}

#[test]
fn old_harbour_is_a_pair_of_careful_hands() {
    keeps_its_promise("old_harbour");
}

#[test]
fn fogmoor_is_a_carousel() {
    keeps_its_promise("fogmoor");
}

#[test]
fn dune_gate_is_a_ferry() {
    keeps_its_promise("dune_gate");
}

#[test]
fn aurora_north_hangs_on_one_fuse() {
    keeps_its_promise("aurora_north");
}

#[test]
fn meridian_travels_in_boxes() {
    keeps_its_promise("meridian");
}

/// The dearest works change the building. Even as a present on the first night none of them turns a
/// late airport back into one that a single old machine wins.
#[test]
fn no_building_work_brings_an_old_machine_back() {
    let old = [Idea::Comb, Idea::Trunk, Idea::Loop];
    let wins: Vec<String> = thread::scope(|scope| {
        let careers: Vec<_> = PUZZLES[1..]
            .iter()
            .flat_map(|puzzle| {
                let works = content(puzzle.airport).airport.works.clone();
                let works = works.into_iter().filter(|work| work.choice.is_some());
                works.map(move |work| (puzzle, work.id))
            })
            .flat_map(|(puzzle, work)| {
                let ideas = old.into_iter().filter(|idea| puzzle.lose.contains(idea));
                ideas.map(move |idea| (puzzle, work.clone(), idea))
            })
            .map(|(puzzle, work, idea)| {
                scope.spawn(move || {
                    let (_, end, line) = end_of(puzzle, 1, idea, Some(&work));
                    println!("{work}: {line}");
                    (end == End::Won).then(|| format!("{work}: {line}"))
                })
            })
            .collect();
        careers.into_iter().filter_map(|career| career.join().expect("the bot plays on")).collect()
    });
    assert!(wins.is_empty(), "{wins:#?}");
}

/// What the table above has to say as a whole.
#[test]
fn no_idea_rules_the_second_half() {
    let ideas = Idea::ALL.map(|(_, idea)| idea);
    for puzzle in &PUZZLES {
        assert!(puzzle.win.len() >= 2, "{} has one answer", puzzle.airport);
    }
    for idea in ideas {
        let wins = PUZZLES.iter().filter(|puzzle| puzzle.win.contains(&idea)).count();
        assert!(wins * 2 <= PUZZLES.len(), "{idea:?} wins {wins} airports");
    }
    for idea in [Idea::Comb, Idea::Trunk, Idea::Loop] {
        let late = &PUZZLES[1..];
        let losses = late.iter().filter(|puzzle| puzzle.lose.contains(&idea)).count();
        assert!(losses >= 3, "{idea:?} loses only {losses} of the last five");
    }
}

/// The world on its last night, with the machine that wins the next day.
fn last_night(airport: &str, idea: Idea, days: u32) -> World {
    let there = content(airport);
    if there.calendar.is_some() {
        let mut night = World::career(there, 1);
        let career = calendar::play_as(night.clone(), 0, days as usize, |world| {
            bot::settle_in(world, Mind::Only(idea));
            night = world.clone();
        });
        assert!(career.is_won, "{airport} is not won with {idea:?}");
        return night;
    }
    let mut before = World::new(there, 1);
    for _ in 0..days {
        bot::prepare(&mut before, None, Mind::Only(idea));
        let mut after = before.clone();
        bot::run_day(&mut after);
        if after.books.finished {
            return before;
        }
        before = after;
    }
    panic!("{airport} is not won with {idea:?}");
}

/// The same night with money for everything and every part unlocked.
fn with_open_purse(world: &World) -> World {
    let mut rich = world.clone();
    let mut content: Content = (*rich.content).clone();
    content.airport.most.clear();
    rich.content = content.into();
    rich.books.money = 100_000_000;
    let every = rich.content.parts.keys().filter(|part| !part.is_fixed()).copied();
    rich.books.parts.extend(every);
    rich
}

/// How many contracts the best copy of the machine of `old` is on target for at `new`.
fn best_copy(old: &World, new: &World) -> (usize, String) {
    let copies = copy::moved(old, new).into_iter();
    let days = copies.map(|place| copy::day_with(new, place).expect("the copy fits"));
    let score = |report: &Report| {
        (report.contracts.iter().filter(|line| line.met).count(), report.delivered)
    };
    let best = days.max_by_key(score).expect("a gate meets");
    let (met, delivered) = score(&best);
    let why = best.damages.first().map(|damage| (damage.bags, damage.why.cause));
    let (from, to) = (&old.content.airport.id, &new.content.airport);
    let line = format!(
        "{from} at {}: at best {delivered} bags, {met} of {} contracts, above all {why:?}",
        to.id, to.goal
    );
    println!("{line}");
    (met, line)
}

/// Contracts of one day with which a machine is good enough for an airport. With a calendar somebody
/// has left before the goal is reached, so two of three of those who fly.
fn enough(world: &World) -> usize {
    (world.books.signed.len() * 2 / 3).min(world.content.airport.goal as usize)
}

#[test]
fn a_machine_carried_over_from_the_airport_before_never_wins() {
    let nights: Vec<Vec<World>> = thread::scope(|scope| {
        let airports: Vec<_> = PUZZLES
            .iter()
            .map(|puzzle| {
                scope.spawn(move || {
                    let nights = puzzle.win.iter();
                    nights.map(|idea| last_night(puzzle.airport, *idea, puzzle.days)).collect()
                })
            })
            .collect();
        airports.into_iter().map(|nights| nights.join().expect("the bot plays on")).collect()
    });
    // The hand that copies is good at it: at home a machine of every airport still does its work.
    for winners in &nights {
        let copies = winners.iter().map(|old| (best_copy(old, &with_open_purse(old)), enough(old)));
        let copies: Vec<((usize, String), usize)> = copies.collect();
        assert!(copies.iter().any(|((met, _), enough)| met >= enough), "{copies:?}");
    }
    let mut wins = Vec::new();
    for (before, after) in nights.iter().zip(&nights[1..]) {
        let rich = with_open_purse(&after[0]);
        for old in before {
            let (met, line) = best_copy(old, &rich);
            if met >= enough(&rich) {
                wins.push(line);
            }
        }
    }
    assert!(wins.is_empty(), "{wins:#?}");
}
