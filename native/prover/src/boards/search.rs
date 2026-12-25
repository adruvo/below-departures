//! Looks for better machines on a board: changes a little, plays the day, keeps what helps and now and then
//! what does not. It knows nothing about ideas, so it is a fair judge of those somebody has built.

mod change;

use sim::part::Config;
use sim::rng::Rng;

use crate::boards::table::{Machine, Numbers, Outcome, Table, machine_of};

/// What a machine is to be best at. The others only decide between equals.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Aim {
    Price,
    Room,
    Time,
}

impl Aim {
    pub const ALL: [Self; 3] = [Self::Price, Self::Room, Self::Time];

    /// The numbers with the wanted one first.
    pub fn order(self, numbers: Numbers) -> Numbers {
        let [price, room, time] = numbers;
        match self {
            Self::Price => [price, room, time],
            Self::Room => [room, price, time],
            Self::Time => [time, price, room],
        }
    }
}

/// How much worse a machine may get at the beginning, in thousandths of the whole.
const WARM: f64 = 60.0;
const COLD: f64 = 0.5;
/// It begins again so often from the best it has.
const ROUNDS: u32 = 4;
/// Numbers of a machine on a small board, as long as there is none.
const USUAL: Numbers = [400, 25, 500];
/// What a lost bag counts, and that not all is well.
const LOST: f64 = 1500.0;
const UNSOLVED: f64 = 400.0;

#[derive(Clone, Debug)]
pub struct Found {
    pub machine: Machine,
    pub outcome: Outcome,
}

/// The best machine for an aim after so many tries, beginning with `first`. `None` when none of them solves
/// the board.
pub fn improve(table: &Table, first: &Machine, aim: Aim, tries: u32, seed: u64) -> Option<Found> {
    let mut rng = Rng::stream(seed, &[17]);
    let mut now = Found { machine: first.clone(), outcome: table.play(first).ok()? };
    let mut best = now.outcome.is_solved.then(|| now.clone());
    for round in 0..ROUNDS {
        let unit = best.as_ref().map_or(USUAL, |best| best.outcome.numbers);
        let unit = aim.order(unit).map(|number| f64::from(number.max(1)));
        now = best.clone().unwrap_or(now);
        let warm = if round == 0 { WARM } else { WARM / 2.0 };
        anneal(table, &mut now, &mut best, (aim, unit), (warm, tries / ROUNDS), &mut rng);
    }
    best.map(|best| tidied(table, best))
}

/// Without the settings that change nothing, or as they were on the board.
fn tidied(table: &Table, mut found: Found) -> Found {
    let first = machine_of(&table.empty).parts;
    for index in 0..found.machine.parts.len() {
        let part = &found.machine.parts[index];
        let old = first.iter().find(|old| (old.cell, old.kind) == (part.cell, part.kind));
        let usual = old.map_or(Config::None, |old| old.config.clone());
        if part.config == usual {
            continue;
        }
        let mut machine = found.machine.clone();
        machine.parts[index].config = usual;
        if table.play(&machine).is_ok_and(|outcome| outcome == found.outcome) {
            found.machine = machine;
        }
    }
    found
}

fn anneal(
    table: &Table,
    now: &mut Found,
    best: &mut Option<Found>,
    (aim, unit): (Aim, [f64; 3]),
    (warm, tries): (f64, u32),
    rng: &mut Rng,
) {
    let wanted = |numbers: Numbers| {
        let [first, second, third] = aim.order(numbers).map(f64::from);
        1000.0 * (first / unit[0] + 0.02 * second / unit[1] + 0.02 * third / unit[2])
    };
    let cost = |outcome: &Outcome| {
        let (delivered, planned) = outcome.bags;
        let missing = f64::from(planned - delivered) / f64::from(planned.max(1));
        let missing = missing + f64::from(outcome.off) / 1000.0;
        let failed = if outcome.is_solved { 0.0 } else { UNSOLVED + LOST * missing };
        wanted(outcome.numbers) + failed
    };
    for step in 0..tries {
        let heat = warm * (COLD / warm).powf(f64::from(step) / f64::from(tries));
        let machine = change::changed(table, &now.machine, rng);
        if machine == now.machine {
            continue;
        }
        // What it may cost at most is known before the day is played, and often it is not worth it.
        let dice = f64::from(rng.below(1 << 20) + 1) / f64::from(1 << 20);
        let most = cost(&now.outcome) - dice.ln() * heat;
        let [price, room] = table.size_of(&machine);
        if wanted([price, room, 0]) > most {
            continue;
        }
        let is_choosy = now.outcome.is_solved && most < wanted([price, room, 0]) + UNSOLVED;
        let outcome = if is_choosy { table.play_well(&machine) } else { table.play(&machine).ok() };
        let Some(outcome) = outcome else { continue };
        if cost(&outcome) <= most {
            *now = Found { machine, outcome };
            let order = |found: &Found| aim.order(found.outcome.numbers);
            if outcome.is_solved && best.as_ref().is_none_or(|best| order(now) < order(best)) {
                *best = Some(now.clone());
            }
        }
    }
}
