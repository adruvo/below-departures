//! The desk needs a way back to all gates and a trunk with room. Then the few bags that came too late
//! leave after all. On a trunk that is too slow they are the last thing it needs.

use super::{changed, slower};
use prover::evening;
use sim::part::PartKind;
use sim::world::World;

/// The desk is for sale on every day of these proofs, also before it arrives.
fn night(airport: &str, day: u32) -> World {
    evening::selling(super::night(airport, day), PartKind::RebookingDesk)
}

const EXPRESS: PartKind = PartKind::ExpressBelt;
const FAST: PartKind = PartKind::FastBelt;
const SLOW: PartKind = PartKind::Belt;

/// Where three trunks end at Aurora North: a belt leads back to their beginning, and whoever is still late
/// then goes to lost and found.
const WAY_BACK: &str = "take 59,6
belt fast_belt 59,6 59,8 57,8 57,5 16,5
put diverter 58,8 west left
rule 58,8 late
put lost_found 58,9 south";
const DESK: &str = "take 59,6 59,7
put rebooking_desk 59,6 south";
/// Two trunks that end beside their beginning, each with a desk on the short way between.
const TWO_DESKS: &str = "take 33,3 57,3
belt fast_belt 33,3 36,3 36,5
put rebooking_desk 35,5 west
belt fast_belt 57,3 60,3 60,5
put rebooking_desk 59,5 west";

/// The money of the day: as it is, with the way back alone, and with the desk on it.
fn compare(world: &World) -> (i64, i64, i64) {
    let back = changed(world, WAY_BACK);
    let desk = changed(&back, DESK);
    let profit = |world: &World| evening::play(world).1.profit;
    let all = (profit(world), profit(&back), profit(&desk));
    println!("{all:?}");
    all
}

fn is_best(world: &World) {
    let (plain, back, desk) = compare(world);
    assert!(desk > plain && desk > back, "{plain} plain, {back} back, {desk} with a desk");
}

fn is_a_mistake(world: &World) {
    let (plain, back, desk) = compare(world);
    assert!(desk + 100 < plain && desk < back, "{plain} plain, {back} back, {desk} with a desk");
}

/// Fifty bags miss the last planes of a long day.
#[test]
fn a_third_of_the_late_bags_leaves_after_all() {
    is_best(&night("aurora_north", 16));
}

#[test]
fn it_helps_where_slower_belts_are_just_too_slow() {
    is_best(&slower(&night("aurora_north", 15), EXPRESS, FAST));
    is_best(&slower(&night("aurora_north", 13), EXPRESS, FAST));
}

/// Everybody comes too late, and those with a new tag take the room of those who could still make it.
#[test]
fn it_chokes_a_trunk_that_is_too_slow_all_day() {
    is_a_mistake(&slower(&night("aurora_north", 16), EXPRESS, FAST));
    is_a_mistake(&slower(&night("aurora_north", 9), FAST, SLOW));
}

/// The next plane leaves from a gate that this loop does not reach.
#[test]
fn it_is_a_mistake_on_a_loop_that_does_not_reach_all_gates() {
    let world = slower(&night("aurora_north", 12), EXPRESS, FAST);
    let (plain, desks) = (evening::play(&world).1, evening::play(&changed(&world, TWO_DESKS)).1);
    assert!(desks.profit + 1000 < plain.profit && desks.delivered < plain.delivered);
}
