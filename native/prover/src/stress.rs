//! The big machine of the performance budget: blocks of a belt loop with junctions, and
//! stores full of early bags beside it. Everything on the loops keeps moving.

use std::sync::Arc;

use sim::bag::{Bag, BagKind};
use sim::content::{Content, Parcel};
use sim::grid::{Area, Cell, Dir};
use sim::part::{PartKind, PartSpec};
use sim::rule::{Condition, Rule, Status};
use sim::wish::Wish;
use sim::world::World;
use sim::{Command, CommandError};

use crate::comb::{leg, put};

/// One block: tiles across and down.
const WIDTH: i16 = 32;
const HEIGHT: i16 = 14;
const STORES: i16 = 13;
const COLUMNS: i16 = 14;
const WINDOWS: i16 = 10;
/// Seconds until the first flight opens, longer than anybody measures, and from one flight to the next.
const LATE: u32 = 6_000;
const A_FLIGHT: u32 = 200;
/// What lies on the belts, in turns.
const KINDS: [BagKind; 7] = [
    BagKind::Cabin,
    BagKind::Trolley,
    BagKind::Duffel,
    BagKind::Cabin,
    BagKind::Box,
    BagKind::PetCrate,
    BagKind::Cabin,
];

/// A world with `blocks` blocks (almost 150 parts and 400 bags each) in the middle of a busy day.
/// With a wish, every single bag has a record.
pub fn world(content: &Content, blocks: i16, wish: Option<Wish>) -> Result<World, CommandError> {
    let mut content = content.clone();
    let airport = &mut content.airport;
    let rows = (blocks + COLUMNS - 1) / COLUMNS;
    airport.size = (COLUMNS * WIDTH + 2, rows * HEIGHT + 4);
    let area = Area { x: 0, y: 0, w: airport.size.0, h: airport.size.1 };
    airport.parcels = vec![Parcel { id: "home".into(), area, cost: 0 }];
    airport.solid.clear();
    airport.built.clear();
    airport.money = u32::MAX / 2;
    airport.parts = PartKind::ALL.into_iter().filter(|kind| !kind.is_fixed()).collect();
    // Flights that open late: their bags stay in the stores and go round on the loops. One after the other, a gate
    // has room for one plane.
    let count = airport.flights.len() as u32;
    airport.day_seconds = LATE + count * A_FLIGHT;
    for (index, flight) in airport.flights.iter_mut().enumerate() {
        flight.open = LATE + index as u32 * A_FLIGHT;
        flight.checkin = (LATE - 2 * A_FLIGHT, LATE - A_FLIGHT);
        flight.close = flight.open + A_FLIGHT / 2;
    }
    airport.contracts[0].flights = airport.flights.iter().map(|it| it.code.clone()).collect();
    airport.signed = vec![airport.contracts[0].id.clone()];
    airport.contracts[0].wish = wish;
    airport.glass = (0..WINDOWS).map(|index| Cell::new(12 + index * WIDTH, 3)).collect();
    let mut world = World::new(Arc::new(content), 1);
    let place = (0..blocks)
        .flat_map(|block| draw_block(1 + block % COLUMNS * WIDTH, 3 + block / COLUMNS * HEIGHT))
        .collect();
    world.apply(Command::Edit { remove: Vec::new(), place })?;
    world.apply(Command::OpenDay)?;
    fill(&mut world);
    Ok(world)
}

fn draw_block(x: i16, y: i16) -> Vec<PartSpec> {
    let (right, bottom) = (x + WIDTH - 2, y + HEIGHT - 2);
    let corners = [(x, y), (right, y), (right, bottom), (x, bottom), (x, y)];
    let mut place = leg(PartKind::FastBelt, &corners);
    // A second lane beside the lower side: a splitter feeds it, a merge brings it back.
    put(&mut place, PartSpec::new(PartKind::Splitter, Cell::new(right - 4, bottom), Dir::West));
    place.extend(leg(PartKind::FastBelt, &[(right - 4, bottom - 1), (x + 4, bottom - 1)]));
    place.push(PartSpec::new(PartKind::FastBelt, Cell::new(x + 4, bottom - 1), Dir::South));
    put(&mut place, PartSpec::new(PartKind::Reader, Cell::new(x + 4, y), Dir::East));
    let never = PartSpec::new(PartKind::Diverter, Cell::new(x + 8, y), Dir::East);
    put(
        &mut place,
        never.with_rule(Rule {
            condition: Condition::Status { status: Status::Unread },
            ..Rule::default()
        }),
    );
    place.push(PartSpec::new(PartKind::FastBelt, Cell::new(x + 8, y + 1), Dir::South));
    for index in 0..STORES {
        let store = Cell::new(x + 3 + index * 2, y + 8);
        place.push(PartSpec::new(PartKind::Store, store, Dir::North));
    }
    place.extend(leg(PartKind::FastBelt, &[(x + 3, y + 3), (x + 1 + STORES * 2, y + 3)]));
    place
}

/// Puts bags on every line: tightly into stores, with gaps on the loops.
fn fill(world: &mut World) {
    let content = Arc::clone(&world.content);
    let mut bags = std::mem::take(&mut world.bags);
    let has_wish = content.airport.contracts[0].wish.is_some();
    let lines: Vec<u32> = world.network.order.clone();
    for id in lines {
        let line = world.network.line_mut(id);
        let kind = world.layout.part(line.lanes[0].part).spec.kind;
        if kind.is_fixed() {
            continue;
        }
        let gap = if kind == PartKind::Store { 0 } else { 260 };
        let mut front = line.length;
        for index in id as usize.. {
            let kind = KINDS[index % KINDS.len()];
            let flight = (index / 5 % content.airport.flights.len()) as u8;
            let length = content.bag(kind).length;
            if front < length {
                break;
            }
            let trace = has_wish.then(Box::default);
            let bag = Bag { read: true, trace, ..Bag::new(kind, flight, 0, length) };
            line.push(bags.check_in(bag), length, front, content.bag(kind).nature);
            front -= length + gap;
        }
    }
    world.bags = bags;
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_stress_machine_keeps_moving() {
        let content = crate::tests::content("puddleton");
        let mut world = world(&content, 3, None).unwrap();
        let bags = world.bags.len();
        assert!(bags > 600, "{bags}");
        for _ in 0..2000 {
            world.step();
        }
        assert_eq!(world.bags.len(), bags);
        let moving = world.network.iter().filter(|(_, line)| line.travel > 2000 * 100).count();
        assert!(moving >= 3 * 5, "{moving} lines ran all the time");
    }
}
