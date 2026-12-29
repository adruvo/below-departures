//! Hands for the hall upstairs: tries every piece in front of every hall and keeps what makes tomorrow better.

use sim::Command;
use sim::upstairs::{Piece, Stall};
use sim::world::World;

use crate::bot;

/// So many bags more are worth a piece on which no contract hangs.
const WORTH: u32 = 10;

/// Every piece that could stand somewhere tomorrow, a signpost and a goodbye once for every flight of its hall.
pub fn choices(world: &World) -> Vec<Stall> {
    let airport = &world.content.airport;
    let mut all = Vec::new();
    for hall in 0..airport.sources.len() as u8 {
        let simple = [Piece::TeaStall, Piece::RopeQueue];
        all.extend(simple.map(|piece| Stall { hall, piece, flight: None }));
        let flights = world.flights.active().map(|(id, _)| &airport.flights[usize::from(id)]);
        let mine = flights.filter(|flight| flight.source == hall);
        all.extend(mine.flat_map(|flight| {
            [Piece::Signpost, Piece::Goodbye].map(|piece| {
                let flight = Some(flight.code.clone());
                Stall { hall, piece, flight }
            })
        }));
    }
    all
}

/// Clears yesterday's pieces away and puts up those that help tomorrow, the best one first. It stops
/// where nothing more helps.
pub fn furnish(world: &mut World) {
    if world.content.airport.upstairs.is_empty() {
        return;
    }
    let cleared = world.apply(Command::Upstairs { stalls: Vec::new() });
    debug_assert!(cleared.is_ok() || world.books.upstairs.is_empty());
    let mut best = tomorrow(world);
    loop {
        let standing = &world.books.upstairs;
        let more = choices(world).into_iter().filter(|stall| !standing.contains(stall));
        let trials = more.filter_map(|stall| {
            let mut trial = world.clone();
            let stalls: Vec<Stall> = standing.iter().cloned().chain([stall]).collect();
            trial.apply(Command::Upstairs { stalls }).ok()?;
            Some((tomorrow(&trial), trial))
        });
        let Some((day, trial)) = trials.max_by_key(|(day, _)| *day) else { return };
        let is_worth_it = day.0 > best.0 || (day.0 == best.0 && day.1 >= best.1 + WORTH);
        if !is_worth_it {
            return;
        }
        (best, *world) = (day, trial);
    }
}

/// Contracts on target and bags on board, if the doors opened now.
fn tomorrow(world: &World) -> (usize, u32) {
    let mut trial = world.clone();
    bot::run_day(&mut trial);
    let report = trial.report();
    report.map_or((0, 0), |report| {
        (report.contracts.iter().filter(|contract| contract.met).count(), report.delivered)
    })
}
