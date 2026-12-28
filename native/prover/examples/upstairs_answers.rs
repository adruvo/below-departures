//! Which piece upstairs helps on a real day, and which one harms? Tries every one of them in front of every hall,
//! where today's machine runs on slower belts and where yesterday's machine has to do today's flights.
//! `cargo run --release -p prover --example upstairs_answers -- fogmoor 6 7 8`

use sim::Command;
use sim::part::{PartKind, PartSpec};
use sim::upstairs::{Piece, Stall};
use sim::world::World;

use prover::evening;

fn main() {
    let words: Vec<String> = std::env::args().skip(1).collect();
    for day in &words[1..] {
        let day: u32 = day.parse().expect("a day");
        let built = evening::with_upstairs(evening::before(&words[0], day));
        let old = evening::with_upstairs(evening::unprepared(&words[0], day));
        let name = format!("{} {day}", words[0]);
        look_at(&format!("{name} as built"), &built);
        look_at(&format!("{name} unprepared"), &old);
        for (from, to) in
            [(PartKind::ExpressBelt, PartKind::FastBelt), (PartKind::FastBelt, PartKind::Belt)]
        {
            look_at(&format!("{name} {from:?} as {to:?}"), &slower(&built, from, to));
        }
    }
}

fn slower(world: &World, from: PartKind, to: PartKind) -> World {
    let of_kind = world.layout.iter().filter(|(_, part)| part.spec.kind == from);
    let place: Vec<PartSpec> =
        of_kind.map(|(_, part)| PartSpec { kind: to, ..part.spec.clone() }).collect();
    let mut world = world.clone();
    let _ = world.apply(Command::Edit { remove: Vec::new(), place });
    world
}

fn look_at(name: &str, world: &World) {
    let (_, plain) = evening::play(world);
    println!("{name}: {} of {}, met {}", plain.delivered, plain.planned, plain.met);
    let mut found = Vec::new();
    for stall in stalls(world) {
        let mut world = world.clone();
        if world.apply(Command::Upstairs { stalls: vec![stall.clone()] }).is_ok() {
            let (_, outcome) = evening::play(&world);
            found.push((stall, outcome.delivered, outcome.met));
        }
    }
    for piece in Piece::ALL {
        let mut mine: Vec<_> = found.iter().filter(|(stall, ..)| stall.piece == piece).collect();
        mine.sort_by_key(|(_, delivered, _)| std::cmp::Reverse(*delivered));
        let ends = mine.first().into_iter().chain(mine.last());
        for (stall, delivered, met) in ends {
            let code = stall.flight.as_deref().unwrap_or("");
            println!("    {piece:?} hall {} {code}: {delivered}, met {met}", stall.hall + 1);
        }
    }
}

fn stalls(world: &World) -> Vec<Stall> {
    let airport = &world.content.airport;
    let mut all = Vec::new();
    for hall in 0..airport.sources.len() as u8 {
        for piece in [Piece::TeaStall, Piece::RopeQueue] {
            all.push(Stall { hall, piece, flight: None });
        }
        for (_, def) in
            world.flights.active().map(|(id, _)| (id, &airport.flights[usize::from(id)]))
        {
            if def.source == hall {
                let flight = Some(def.code.clone());
                all.push(Stall { hall, piece: Piece::Signpost, flight });
            }
        }
    }
    all
}
