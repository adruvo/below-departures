//! The evening after the goal at the last airport: whoever is content has built the dome, and seven small
//! planes fly over the machine as it stands.

use prover::bot::{self, Mind};
use prover::calendar;
use prover::machine::Idea;
use sim::Command;
use sim::farewell::Farewell;
use sim::incident::End;
use sim::world::{Time, World};

use crate::content;

const DAYS: usize = 12;
const LAST: &str = "homecoming";

fn after_the_goal(idea: Idea) -> World {
    let career = calendar::play(content("meridian"), 1, 0, Mind::Only(idea), DAYS);
    assert!(career.is_won, "{idea:?} has not reached the goal");
    career.world
}

fn card(world: &World) -> String {
    let diary = world.books.diary.as_ref().expect("a calendar");
    diary.tonight.as_ref().map(|played| played.card.clone()).unwrap_or_default()
}

#[test]
fn the_machine_of_the_goal_brings_everybody_home() {
    for idea in [Idea::Doors, Idea::Hours] {
        let mut world = after_the_goal(idea);
        assert!(world.has_work("dome_3"), "nobody has built the dome");
        assert_eq!(card(&world), LAST);
        assert!(world.books.has_signed(LAST), "they are on their way");
        assert_eq!(world.flights.active().count(), 7, "nobody else flies");
        bot::run_day(&mut world);
        let report = world.report().expect("a day");
        assert_eq!(report.contracts.len(), 1);
        assert!(report.contracts[0].met, "{idea:?}: {report:?}");
        assert_ne!(card(&world), LAST, "it comes once");
        assert!(world.flights.active().count() > 30, "the airport goes on");
    }
}

#[test]
fn whoever_clears_the_hall_that_evening_gets_another_one() {
    let mut world = after_the_goal(Idea::Doors);
    let built = world.apply(bot::rebuild(&world, Vec::new()));
    assert_eq!(built, Ok(()));
    bot::run_day(&mut world);
    assert!(!world.books.has_fulfilled(LAST));
    assert_eq!(card(&world), LAST, "it comes again");
    assert_eq!(world.flights.active().count(), 7);
    bot::settle_in(&mut world, Mind::Open);
    bot::run_day(&mut world);
    assert!(world.books.has_fulfilled(LAST));
}

/// Runs the day of the last bag. `meddle` is asked after every tick.
fn see_off(world: &mut World, mut meddle: impl FnMut(&mut World, Farewell)) -> Vec<Farewell> {
    assert_eq!(world.apply(Command::OpenDay), Ok(()));
    let mut seen: Vec<Farewell> = Vec::new();
    while world.time == Time::Day {
        world.step();
        let Some(now) = world.farewell() else { continue };
        if seen.last() != Some(&now) {
            seen.push(now);
        }
        meddle(world, now);
    }
    seen
}

fn end_of(world: &World) -> Option<String> {
    let flags = world.books.memory.flags.iter();
    flags.filter_map(|flag| flag.strip_prefix("quill_home_")).next_back().map(str::to_owned)
}

#[test]
fn the_last_bag_comes_when_everybody_else_is_gone() {
    for idea in [Idea::Doors, Idea::Hours] {
        let mut world = after_the_goal(idea);
        assert_eq!(world.farewell(), None, "it is still night");
        let seen = see_off(&mut world, |_, _| {});
        assert!(
            seen.iter().filter(|now| now.at.is_some()).all(|now| now.is_last),
            "{idea:?}: {:?}",
            &seen[..seen.len().min(4)]
        );
        assert!(seen.iter().any(|now| now.is_last && now.at.is_none() && now.end.is_none()));
        assert_eq!(seen.last().and_then(|now| now.end), Some(End::Home), "{idea:?}");
        assert_eq!(end_of(&world).as_deref(), Some("home"));
    }
}

/// A machine that never lets the bag through still comes to an end.
#[test]
fn a_last_bag_that_is_stuck_ends_the_day_as_well() {
    let mut world = after_the_goal(Idea::Doors);
    let mut cut = 0;
    let seen = see_off(&mut world, |world, now| {
        let Some(cell) = now.at.filter(|_| cut == 0) else { return };
        let ahead = world.layout.at(cell).map(|id| world.layout.part(id).spec.clone());
        if let Some(part) = ahead {
            let next = part.cell.step(part.dir);
            cut += usize::from(
                world.apply(Command::Edit { remove: vec![next], place: Vec::new() }).is_ok(),
            );
        }
    });
    assert_eq!(cut, 1);
    assert_eq!(seen.last().and_then(|now| now.end), None, "it stood there until the end");
    assert_eq!(end_of(&world).as_deref(), Some("missed"));
}

#[test]
fn an_empty_hall_has_an_end_too() {
    let mut world = after_the_goal(Idea::Doors);
    assert_eq!(world.apply(bot::rebuild(&world, Vec::new())), Ok(()));
    see_off(&mut world, |_, _| {});
    assert_eq!(end_of(&world).as_deref(), Some("missed"));
}
