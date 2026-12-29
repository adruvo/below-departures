//! The box machine. In front of a short door it is what gets a full plane on board; on a belt that many
//! flights share it closes one half-empty box after the other and holds up everybody.

use prover::bot;
use prover::evening::{self, Outcome};
use sim::Command;
use sim::part::{PartKind, PartSpec};
use sim::world::World;

use crate::night;

/// Fields along the way through a box machine.
const LONG: usize = 3;

fn play(world: &World) -> Outcome {
    evening::play(world).1
}

fn is_packer(spec: &PartSpec) -> bool {
    spec.kind == PartKind::BoxMachine
}

/// The same hall without a single box: where a machine stood the belt goes on.
fn loose(world: &World) -> World {
    let plan = world.layout.iter().filter(|(_, part)| !part.spec.kind.is_fixed());
    let through = |spec: &PartSpec| {
        let way = std::iter::successors(Some(spec.cell), |cell| Some(cell.step(spec.dir)));
        way.take(LONG).map(|cell| PartSpec::new(PartKind::FastBelt, cell, spec.dir)).collect()
    };
    let plan = plan.flat_map(|(_, part)| {
        if is_packer(&part.spec) { through(&part.spec) } else { vec![part.spec.clone()] }
    });
    let mut world = world.clone();
    let built = world.apply(bot::rebuild(&world, plan.collect()));
    assert_eq!(built, Ok(()));
    world
}

/// Somebody packs right behind the halls, where every belt still carries many flights. Of all straight pieces
/// of belt with room for a machine this is the one that does most harm.
fn worst_place(world: &World) -> Outcome {
    let next = |spec: &PartSpec| {
        world.layout.part_at(spec.cell.step(spec.dir)).map(|part| part.spec.clone())
    };
    let goes_on =
        |spec: &PartSpec| next(spec).filter(|next| next.kind.is_belt() && next.dir == spec.dir);
    let straight =
        world.layout.iter().map(|(_, part)| &part.spec).filter(|spec| {
            spec.kind.is_belt() && goes_on(spec).as_ref().and_then(goes_on).is_some()
        });
    let build = |spec: &PartSpec| {
        let machine = PartSpec::new(PartKind::BoxMachine, spec.cell, spec.dir);
        let mut world = world.clone();
        world.apply(Command::Edit { remove: Vec::new(), place: vec![machine] }).ok().map(|()| world)
    };
    let tried = straight.step_by(9).filter_map(build).map(|world| play(&world));
    tried.min_by_key(|seen| seen.delivered).expect("there is room for a machine")
}

/// From the first evening to the last: half of the bags stand in front of a door that is shut.
#[test]
fn nobody_gets_a_full_plane_through_a_short_door_without_boxes() {
    for day in 1..=8 {
        let world = night("meridian", day);
        let (boxed, loose) = (play(&world), play(&loose(&world)));
        println!("day {day}: {} of {}, loose {}", boxed.delivered, boxed.planned, loose.delivered);
        assert!(boxed.delivered * 100 >= boxed.planned * 98, "day {day}: {boxed:?}");
        assert!(
            loose.delivered * 10 <= boxed.planned * 6 && loose.met == 0,
            "day {day}: {loose:?}"
        );
    }
}

/// One machine more, in the wrong place: another flight, another box.
#[test]
fn on_a_belt_of_many_flights_it_is_a_mistake() {
    for day in [3, 4, 5] {
        let world = night("meridian", day);
        let (own, worse) = (play(&world), worst_place(&world));
        println!(
            "day {day}: {} and {} {}, with one more {} and {} {}",
            own.delivered, own.met, own.profit, worse.delivered, worse.met, worse.profit
        );
        assert!(
            worse.delivered * 3 < own.delivered * 2 && worse.met < own.met,
            "day {day}: {worse:?}"
        );
    }
}
