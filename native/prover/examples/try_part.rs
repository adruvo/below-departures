//! A machine of a recorded career on its real day, with and without some orders:
//! `cargo run --release -p prover --example try_part -- costa_mirage 9 orders.txt more.txt`.
//! With `KEEP` set to a file the last of these halls is saved there, for `save=` of tools/shot.gd.
//! Without orders it draws the hall with its fields numbered and says who flies.

use prover::picture;
use prover::{evening, orders};
use sim::world::World;

fn main() {
    let words: Vec<String> = std::env::args().skip(1).collect();
    let day = words.get(1).and_then(|word| word.parse().ok()).unwrap_or(1);
    let world = evening::before(&words[0], day);
    if words.len() < 3 {
        draw(&world);
        board(&world);
    }
    tell("as it was", &world);
    for file in &words[2..] {
        let text = std::fs::read_to_string(file).expect("the orders are there");
        let mut changed = world.clone();
        changed.books.money += 1_000_000;
        match orders::follow(&mut changed, &text) {
            Ok(()) => {
                if let Some(target) = std::env::var_os("KEEP") {
                    std::fs::write(target, changed.to_json()).expect("the folder exists");
                }
                draw(&changed);
                tell(file, &changed);
            }
            Err(error) => println!("{file}: {error:?}"),
        }
    }
}

fn draw(world: &World) {
    let width = world.layout.size().0;
    let numbers = |step: i16| (0..width).map(move |x| char::from(b'0' + (x / step % 10) as u8));
    println!("   {}\n   {}", numbers(10).collect::<String>(), numbers(1).collect::<String>());
    for (row, line) in picture::of(world).lines().enumerate() {
        println!("{:2} {line}", row % usize::from(world.layout.size().1 as u16));
    }
}

fn board(world: &World) {
    for (id, flight) in world.flights.active() {
        let def = &world.content.airport.flights[usize::from(id)];
        let cell = world.content.airport.stands[usize::from(flight.stand)].cell;
        println!(
            "{} hall {} at {:?}, {} bags {:?}, gate {} at {cell:?} {} to {}, called {}, {:?} {:?}",
            def.code,
            flight.source,
            world.content.airport.sources[usize::from(flight.source)].cell,
            flight.arrivals.len(),
            def.checkin,
            flight.stand + 1,
            flight.open / 20,
            flight.close / 20,
            flight.announced / 20,
            def.mix,
            def.transfers,
        );
    }
    println!("{:?} money {} sold {:?}", world.effects, world.books.money, world.parts_on_sale());
}

fn tell(what: &str, world: &World) {
    let (after, outcome) = evening::play(world);
    println!("{what}: {outcome:?}");
    let report = after.report().expect("the day is over");
    println!("  {:?} blown {} peak {}", report.losses, after.fuse.blown, after.fuse.peak);
    for damage in report.damages.iter().take(5) {
        println!("  {:3} {:?} at {:?}", damage.bags, damage.why.cause, damage.why.place);
    }
}
