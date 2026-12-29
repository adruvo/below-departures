//! Plays the calendars of `content/evenings` and prints every day:
//! `cargo run --release -p prover --example calendars -- [AIRPORT] [SEEDS] [IDEA] [DAYS]`. The idea `clumsy`
//! is no machine but an average player, see `prover::clumsy`; `lost` lets nobody sign for a week first. `KEEP` in the
//! environment is a folder for the night after each career, to open with `save=` in the tools. With `stay AIRPORT` it looks
//! for contracts that may still fly on the last day: every choice with the right number of bags, and how
//! many of them a bot with enough money keeps on target.

use std::path::Path;
use std::sync::{Arc, Mutex};

use prover::bot::{self, Mind};
use prover::calendar::{self, Career};
use prover::clumsy;
use prover::evening;
use prover::machine::Idea;
use sim::content::Content;
use sim::evening::Calendar;
use sim::evening::check::bags_of;
use sim::world::World;

const THREADS: usize = 4;
/// Days until a career counts as lost.
const MOST: usize = 14;
const PLENTY: u32 = 1_000_000;

fn main() {
    let words: Vec<String> = std::env::args().skip(1).collect();
    if words.first().is_some_and(|word| word == "stay") {
        return stay(words.get(1).map_or("puddleton", String::as_str));
    }
    let only = words.first().map_or("", String::as_str);
    let seeds: u64 = words.get(1).and_then(|word| word.parse().ok()).unwrap_or(5);
    let player = words.get(2).map_or("", String::as_str);
    let known =
        words.get(2).and_then(|name| Idea::ALL.into_iter().find(|(known, _)| known == name));
    let most: usize = words.get(3).and_then(|word| word.parse().ok()).unwrap_or(MOST);
    let mind = known.map_or(Mind::Open, |(_, idea)| Mind::Only(idea));
    let airports = evening::airports().into_iter().filter(|id| id.starts_with(only));
    let careers =
        airports.flat_map(|id| (1..=seeds).flat_map(move |seed| [(id, seed, 0), (id, seed, 1)]));
    let next = Mutex::new(careers);
    std::thread::scope(|scope| {
        for _ in 0..THREADS {
            scope.spawn(|| {
                while let Some((id, seed, choice)) =
                    next.lock().ok().and_then(|mut next| next.next())
                {
                    let content = Arc::new(Content::read(id, read).expect("content is valid"));
                    let calendar = content.calendar.clone().expect("it has a calendar");
                    let career = match player {
                        "clumsy" => clumsy::play(content, seed, choice, most),
                        "lost" => {
                            let mut world = World::career(content, seed);
                            (0..MOST / 2).for_each(|_| bot::run_day(&mut world));
                            calendar::play_from(world, choice, mind, MOST * 2)
                        }
                        _ => calendar::play(content, seed, choice, mind, most),
                    };
                    if let Some(folder) = std::env::var_os("KEEP") {
                        let file = Path::new(&folder).join(format!("{id}_{seed}_{choice}.json"));
                        std::fs::write(file, career.world.to_json()).expect("KEEP exists");
                    }
                    println!("{}", tell(id, seed, choice, &calendar, &career));
                }
            });
        }
    });
}

fn stay(id: &str) {
    let content = Content::read(id, read).expect("content is valid");
    let calendar = content.calendar.clone().expect("it has a calendar");
    let mut content = calendar.content(&content, |evening| {
        evening.letter.people.first().map(|person| person.id.as_str())
    });
    content.airport.troubles = None;
    content.airport.money = PLENTY;
    let last = calendar.evenings.last().expect("a finale");
    let fixed = &last.letter.contracts;
    let all = calendar.evenings.iter().flat_map(|evening| &evening.letter.contracts);
    let free: Vec<&String> = all.filter(|id| !fixed.contains(id)).collect();
    let sets = (0..1_u32 << free.len()).map(|bits| {
        let mine = free.iter().enumerate().filter(|(at, _)| bits >> at & 1 == 1);
        fixed.iter().chain(mine.map(|(_, id)| *id)).cloned().collect::<Vec<String>>()
    });
    let bags = |set: &[String]| set.iter().map(|id| bags_of(&content, id)).sum::<u32>();
    let fits = |set: &Vec<String>| {
        (calendar.load * 95 / 100..=calendar.load * 105 / 100).contains(&bags(set))
    };
    let next = Mutex::new(sets.filter(fits));
    std::thread::scope(|scope| {
        for _ in 0..THREADS {
            scope.spawn(|| {
                while let Some(set) = next.lock().ok().and_then(|mut next| next.next()) {
                    let mut tonight = content.clone();
                    tonight.airport.signed.clone_from(&set);
                    let mut world = World::new(Arc::new(tonight), 1);
                    let parts = content.airport.unlocks.iter().flat_map(|unlock| &unlock.parts);
                    world.books.parts.extend(parts);
                    bot::settle_in(&mut world, Mind::Open);
                    bot::run_day(&mut world);
                    let Some(report) = world.report() else { continue };
                    let met = report.contracts.iter().filter(|contract| contract.met).count();
                    let percent = report.delivered * 100 / report.planned.max(1);
                    println!(
                        "{:3}% {met} of {} met {percent:3}% of {} bags {set:?}",
                        met * 100 / set.len(),
                        set.len(),
                        report.planned
                    );
                }
            });
        }
    });
}

fn tell(id: &str, seed: u64, choice: usize, calendar: &Calendar, career: &Career) -> String {
    let goal_day = career.days.last().map_or(0, |day| day.report.planned * 100 / calendar.load);
    let mut text = format!(
        "{id} seed {seed} choice {choice}: won {} on day {}, {} of {} fulfilled, goal day {goal_day}%\n",
        career.is_won,
        career.days.len(),
        career.fulfilled.len(),
        calendar.goal,
    );
    for day in &career.days {
        let card = day.card.as_deref().unwrap_or("(quiet)");
        let missed = day.report.contracts.iter().filter(|contract| !contract.met);
        let missed: Vec<String> =
            missed.map(|contract| format!("{} {}", contract.contract, contract.percent)).collect();
        text += &format!(
            "  {card:22} {:4} bags {:3}% power {}% {} out {} contracts {} bars, missed {missed:?} money {} came {:?} left {:?}\n",
            day.report.planned,
            day.report.delivered * 100 / day.report.planned.max(1),
            day.power.0,
            day.power.1,
            day.report.contracts.len(),
            day.bars,
            day.money,
            day.coming,
            day.left,
        );
        for stall in &day.upstairs {
            let flight = stall.flight.as_deref().unwrap_or("");
            text += &format!("      upstairs {:?} hall {} {flight}\n", stall.piece, stall.hall + 1);
        }
        for damage in day.report.damages.iter().take(2) {
            text += &format!("      {damage:?}\n");
        }
    }
    text
}

fn read(path: &str) -> String {
    let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../content");
    std::fs::read_to_string(root.join(path)).expect("content files exist")
}
