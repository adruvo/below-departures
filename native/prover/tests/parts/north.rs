//! What came with Aurora North, on the evenings of its calendar: bars that watch the fuse, and the corner in
//! which people say goodbye. Each is the best answer once and a mistake somewhere else.

use std::sync::LazyLock;

use prover::evening;
use prover::machine::Idea;
use sim::Command;
use sim::hold::Until;
use sim::part::{Config, PartKind, PartSpec};
use sim::upstairs::Piece;
use sim::world::World;

use super::upstairs::{evening_of, is_the_best, nights, worth};

static SHIFTS: LazyLock<Vec<World>> = LazyLock::new(|| nights("aurora_north", Idea::Shifts));

/// The same machine, every bar replaced by what `other` makes of it.
fn with_bars_as(world: &World, other: &dyn Fn(&PartSpec) -> PartSpec) -> World {
    let bars = world.layout.iter().map(|(_, part)| &part.spec);
    let place: Vec<PartSpec> =
        bars.filter(|spec| spec.kind == PartKind::HoldBar).map(other).collect();
    assert!(!place.is_empty());
    let mut world = world.clone();
    world.books.money += 10_000;
    world.apply(Command::Edit { remove: Vec::new(), place }).expect("a field for a field");
    world
}

fn belt(bar: &PartSpec) -> PartSpec {
    PartSpec::new(PartKind::FastBelt, bar.cell, bar.dir)
}

fn careful(bar: &PartSpec) -> PartSpec {
    PartSpec { config: Config::Hold(Until::Fuse(40)), ..bar.clone() }
}

/// Bags and dark moments of an evening with the bars as they are, and with something else in their place.
fn compare(card: &str, other: &dyn Fn(&PartSpec) -> PartSpec) -> [(i64, u32); 2] {
    let world = evening_of(&SHIFTS, card);
    [world.clone(), with_bars_as(world, other)].map(|world| {
        let (after, day) = evening::play(&world);
        println!("{card}: {} of {}, dark {}", day.delivered, day.planned, after.fuse.blown);
        (i64::from(day.delivered), after.fuse.blown)
    })
}

/// Three fields decide about half of the bags.
#[test]
fn bars_that_watch_the_fuse_save_the_evenings_with_little_power() {
    for card in ["the_cable", "northern_lights"] {
        let [(barred, dark), (plain, often)] = compare(card, &belt);
        assert!(barred - plain >= 300 && dark == 0 && often >= 2);
    }
}

/// Shut already when the wires are lukewarm, bars hold up bags for which there was power.
#[test]
fn a_bar_that_is_too_careful_costs_bags() {
    let [(usual, _), (careful, _)] = compare("the_cable", &careful);
    assert!(usual - careful >= 40);
}

/// On an evening with nearly enough power they are worth a handful of bags.
#[test]
fn bars_hardly_bring_anything_while_there_is_power() {
    let [(barred, _), (plain, often)] = compare("teams_of_ten", &belt);
    assert!((0..=5).contains(&(barred - plain)) && often <= 1);
}

/// Three planes of the evening leave from the same side, and one of them can wait.
#[test]
fn a_goodbye_corner_takes_the_right_flight_out_of_the_rush() {
    let world = evening_of(&SHIFTS, "long_goodbyes");
    let (bags, met) = worth(world, 3, Piece::Goodbye, Some("ST"));
    assert!(bags >= 50 && met >= 2);
    is_the_best(world, 3, Piece::Goodbye, Some("ST"));
}

/// Its gate closes before the last kiss.
#[test]
fn a_goodbye_corner_is_a_mistake_for_a_flight_in_a_hurry() {
    let world = evening_of(&SHIFTS, "long_goodbyes");
    let (bags, met) = worth(world, 3, Piece::Goodbye, Some("IC"));
    assert!(bags <= -100 && met <= -1);
}
