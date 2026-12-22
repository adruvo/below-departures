//! Prints one line for each quarter of a career: the money in the till, what was for sale, what the
//! bot had bought since the last line, and how much of the owned floor carries machines.
//! `cargo run --release -p prover --example ledger -- aurora_north 1 15`, days are the career's length

use std::path::Path;
use std::sync::Arc;

use prover::bot::{self, Mind};
use sim::content::Content;
use sim::grid::Cell;
use sim::world::World;

fn main() {
    let mut words = std::env::args().skip(1);
    let airport = words.next().unwrap_or_else(|| "puddleton".into());
    let mut number =
        |default: u32| words.next().and_then(|word| word.parse().ok()).unwrap_or(default);
    let (seed, days) = (number(1), number(16));
    let mut world = World::new(content(&airport), u64::from(seed));
    let mut owned = bought(&world);
    for day in 1..=days {
        bot::prepare(&mut world, None, Mind::Open);
        let (used, land) = floor(&world);
        bot::run_day(&mut world);
        if day * 4 % days >= 4 && day != days {
            continue;
        }
        let now = bought(&world);
        let new: Vec<&String> = now.iter().filter(|name| !owned.contains(name)).collect();
        println!(
            "{airport} {:3}% day {day:2} money {:6} floor {used:4}/{land:4} {:2}% bags {:5} goal {} bought {new:?} for sale {:?}",
            day * 100 / days,
            world.books.money,
            used * 100 / land.max(1),
            world.report().map_or(0, |report| report.delivered),
            world.books.finished,
            for_sale(&world)
        );
        owned = now;
    }
    draw(&world);
}

fn floor(world: &World) -> (usize, usize) {
    let cells = cells(world);
    let used = cells.iter().filter(|cell| world.layout.part_at(**cell).is_some()).count();
    (used, cells.iter().filter(|cell| world.layout.is_usable(**cell)).count())
}

fn cells(world: &World) -> Vec<Cell> {
    let (width, height) = world.content.airport.size;
    (0..height).flat_map(|y| (0..width).map(move |x| Cell::new(x, y))).collect()
}

fn bought(world: &World) -> Vec<String> {
    let land = (0..world.content.airport.parcels.len())
        .filter(|parcel| world.layout.owns_parcel(*parcel))
        .map(|parcel| format!("land {parcel}"));
    land.chain(world.books.works.iter().cloned()).collect()
}

fn for_sale(world: &World) -> Vec<String> {
    let airport = &world.content.airport;
    let land = airport.parcels.iter().enumerate();
    let land = land.filter(|(id, _)| !world.layout.owns_parcel(*id));
    let works = airport.works.iter().filter(|work| !world.has_work(&work.id));
    land.map(|(id, parcel)| format!("land {id} {}", parcel.cost))
        .chain(works.map(|work| format!("{} {}", work.id, work.cost)))
        .collect()
}

/// `#` machine, `.` own floor, space not ours or built up.
fn draw(world: &World) {
    let (width, height) = world.content.airport.size;
    for y in 0..height {
        let row = (0..width).map(|x| {
            let cell = Cell::new(x, y);
            match (world.layout.part_at(cell), world.layout.is_usable(cell)) {
                (Some(_), _) => '#',
                (None, true) => '.',
                (None, false) => ' ',
            }
        });
        println!("{}", row.collect::<String>());
    }
}

fn content(airport: &str) -> Arc<Content> {
    let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../content");
    let read = |path: &str| std::fs::read_to_string(root.join(path)).expect("content files exist");
    let airport = read(&format!("airports/{airport}.json"));
    let content =
        Content::parse(&read("parts.json"), &read("bags.json"), &read("airlines.json"), &airport);
    Arc::new(content.expect("content is valid"))
}
