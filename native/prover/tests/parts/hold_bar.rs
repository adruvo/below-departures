//! The bar saves power: what lies behind it stands, and bags pass in one go instead of one by one.
//! It never brings bags faster, and in the wrong place it brings them too late.

use super::{changed, night, slower};
use prover::evening::{self, Outcome};
use sim::part::PartKind;
use sim::world::World;

const EXPRESS: PartKind = PartKind::ExpressBelt;
const FAST: PartKind = PartKind::FastBelt;
/// Power for a hundred bags that earns the best medal at Aurora North.
const GOLD: u32 = 100;

fn day(world: &World) -> Outcome {
    let outcome = evening::play(world).1;
    println!("{outcome:?}");
    outcome
}

fn earns_the_medal(number: u32, bars: &str) {
    let world = night("aurora_north", number);
    let (plain, held) = (day(&world), day(&changed(&world, bars)));
    assert_eq!((held.delivered, held.met), (plain.delivered, plain.met));
    assert!(plain.energy > GOLD && held.energy <= GOLD);
}

fn is_a_mistake(world: &World, bar: &str) {
    let (plain, held) = (day(world), day(&changed(world, bar)));
    assert!(held.delivered + 100 < plain.delivered && held.energy > plain.energy);
}

/// The long belts stand until noon, and each hall waits for its gate.
#[test]
fn three_bars_earn_the_medal_for_power() {
    let halls =
        "put hold_bar 2,5 north\nhold 2,5 gate 2\nput hold_bar 2,14 north\nhold 2,14 gate 3";
    earns_the_medal(4, &format!("put hold_bar 20,3 east\nhold 20,3 hour 60\n{halls}"));
}

/// Express belts draw more than the house has. A belt that rests between two groups leaves them the power.
#[test]
fn one_bar_keeps_the_fuse_in_a_hall_of_express_belts() {
    let world = slower(&night("aurora_north", 5), FAST, EXPRESS);
    let (plain, held) =
        (day(&world), day(&changed(&world, "put hold_bar 2,5 north\nhold 2,5 bags 10")));
    assert!(held.delivered > plain.delivered + 500, "and the fuse blows once and not four times");
}

/// Two gates share a trunk that is too slow. Bags for a gate that is shut stay off it.
#[test]
fn a_bar_keeps_early_bags_off_a_full_trunk() {
    let world = slower(&night("meridian", 8), EXPRESS, FAST);
    let bars =
        "put hold_bar 58,8 north\nhold 58,8 gate 3\nput hold_bar 38,15 north\nhold 38,15 gate 8";
    let (plain, held) = (day(&world), day(&changed(&world, bars)));
    assert!(held.delivered >= plain.delivered + 40 && held.energy < plain.energy);
}

/// Everybody waits on the trunk for one gate.
#[test]
fn a_bar_for_one_gate_on_the_belt_of_all_is_a_mistake() {
    is_a_mistake(&night("aurora_north", 14), "put hold_bar 13,7 east\nhold 13,7 gate 6");
}

#[test]
fn a_bar_that_opens_at_noon_is_too_late_for_the_morning() {
    is_a_mistake(&night("aurora_north", 7), "put hold_bar 38,1 north\nhold 38,1 hour 180");
}

/// The belt it looks at is hardly ever free.
#[test]
fn a_bar_tied_to_a_busy_belt_is_a_mistake() {
    is_a_mistake(&night("aurora_north", 6), "put hold_bar 14,10 north\nhold 14,10 field 14,12");
}
