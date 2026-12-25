//! What the rebooking counter upstairs is worth: the evenings of an airport with and without it, as they are built and with
//! belts one class slower. `cargo run --release -p prover --example desk_answers -- aurora_north 5 6 7`

use prover::evening;
use sim::Command;
use sim::event::Loss;
use sim::part::{PartKind, PartSpec};
use sim::world::World;

fn main() {
    let words: Vec<String> = std::env::args().skip(1).collect();
    let airport = &words[0];
    for word in &words[1..] {
        let mut world = evening::before(airport, word.parse().expect("a day"));
        world.books.money += 100_000;
        look_at(&format!("{airport} {word}"), &world);
        for (from, to) in
            [(PartKind::ExpressBelt, PartKind::FastBelt), (PartKind::FastBelt, PartKind::Belt)]
        {
            let place: Vec<PartSpec> = (world.layout.iter())
                .filter(|(_, part)| part.spec.kind == from)
                .map(|(_, part)| PartSpec { kind: to, ..part.spec.clone() })
                .collect();
            let mut other = world.clone();
            let is_changed = !place.is_empty();
            if is_changed && other.apply(Command::Edit { remove: Vec::new(), place }).is_ok() {
                look_at(&format!("{airport} {word} {from:?} as {to:?}"), &other);
            }
        }
    }
}

fn look_at(name: &str, world: &World) {
    let plain = evening::play(world).1;
    let (after, with) = evening::play(&evening::with_counter(world.clone()));
    let losses = after.report().map(|report| report.losses.clone()).unwrap_or_default();
    let new_tags = losses.get(&Loss::Rebooked).unwrap_or(&0);
    println!("{name}: {} -> {}, {new_tags} rebooked", plain.profit, with.profit);
}
