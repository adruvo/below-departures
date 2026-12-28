//! The rebooking counter upstairs needs a way back to all gates past a reader, and a trunk with room. Then the few
//! bags that came too late leave after all. On a trunk that is too slow they are the last thing it needs.

use super::{night, slower};
use prover::evening;
use sim::part::PartKind;
use sim::world::World;

const EXPRESS: PartKind = PartKind::ExpressBelt;
const FAST: PartKind = PartKind::FastBelt;
const SLOW: PartKind = PartKind::Belt;

/// The money of the day without the counter and with it.
fn compare(world: World) -> (i64, i64) {
    let plain = evening::play(&world).1.profit;
    let desk = evening::play(&evening::with_counter(world)).1.profit;
    println!("{plain} plain, {desk} with the counter");
    (plain, desk)
}

/// Sixty-five bags get another plane.
#[test]
fn it_saves_an_evening_of_the_harbour() {
    let (plain, desk) = compare(slower(&night("old_harbour", 10), EXPRESS, FAST));
    assert!(desk > plain + 100);
}

#[test]
fn it_helps_where_slower_belts_are_just_too_slow() {
    for day in [6, 7] {
        let (plain, desk) = compare(slower(&night("meridian", day), FAST, SLOW));
        assert!(desk > plain + 50);
    }
}

/// Everybody comes too late, and those with a new tag take the room of those who could still make it.
#[test]
fn it_chokes_a_trunk_that_is_too_slow_all_day() {
    for day in [7, 8] {
        let (plain, desk) = compare(slower(&night("old_harbour", day), FAST, SLOW));
        assert!(desk + 150 < plain);
    }
}

/// Nine bags with a new tag, and a contract that is missed for them.
#[test]
fn nine_bags_can_cost_a_contract() {
    let (plain, desk) = compare(slower(&night("meridian", 13), EXPRESS, FAST));
    assert!(desk + 500 < plain);
}

/// Belts that are a little too slow, on a machine that leads every bag past a second reader anyway.
#[test]
fn it_saves_an_evening_of_meridian() {
    let world = slower(&night("meridian", 12), FAST, SLOW);
    let (plain, with) = (evening::play(&world).1, evening::play(&evening::with_counter(world)).1);
    assert!(with.profit > plain.profit + 800, "{} and {}", plain.profit, with.profit);
}
