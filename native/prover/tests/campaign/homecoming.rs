//! The evening after the goal at the last airport: whoever is content has built the dome, and seven small
//! planes fly over the machine as it stands.

use prover::bot::{self, Mind};
use prover::calendar;
use prover::machine::Idea;
use sim::world::World;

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
