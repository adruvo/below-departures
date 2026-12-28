//! The diggers of Dune Gate ask which road they may close. Both answers are right for somebody, and whoever does
//! not bring people home does not finish the airport.

use std::cell::RefCell;
use std::sync::Arc;

use prover::bot::Mind;
use prover::evening;
use prover::machine::Idea;
use prover::{asked, bot, calendar};
use sim::Command;
use sim::incident::Target;
use sim::world::World;

const QUESTION: &str = "which_road";
const EVENING: &str = "roadworks";
const MOST: usize = 9;

/// The night of the question in careers with one idea, everything built for tomorrow.
fn nights(idea: Idea) -> Vec<World> {
    let nights = RefCell::new(Vec::new());
    for seed in 1..=4 {
        let start = World::career(Arc::new(evening::content("dune_gate")), seed);
        calendar::play_with(start, 0, Mind::Only(idea), MOST, |world| {
            let tonight = world.books.diary.as_ref().and_then(|diary| diary.tonight.as_ref());
            if tonight.is_some_and(|played| played.card == EVENING) {
                nights.borrow_mut().push(world.clone());
            }
        });
    }
    nights.into_inner()
}

/// Bags that arrive in time after this answer.
fn after(night: &World, choice: &str, percent: u32) -> u32 {
    let mut day = asked::with_bags(night, percent);
    let (incident, choice, on) = (QUESTION.to_owned(), choice.to_owned(), Target::default());
    day.apply(Command::Decide { incident, choice, on }).expect("the diggers ask");
    bot::run_day(&mut day);
    day.report().expect("the day is over").delivered
}

#[test]
fn each_road_is_the_better_one_for_somebody() {
    let (mut west, mut east) = (0, 0);
    for idea in [Idea::Carts, Idea::Isles] {
        for (index, night) in nights(idea).iter().enumerate() {
            for percent in [100, 130] {
                let answers = [after(night, "west", percent), after(night, "east", percent)];
                println!(
                    "{idea:?} {index} at {percent}%: west {}, east {}",
                    answers[0], answers[1]
                );
                west += u32::from(answers[0] > answers[1]);
                east += u32::from(answers[1] > answers[0]);
            }
        }
    }
    assert!(west > 0 && east > 0, "west was better {west} times, east {east} times");
}

#[test]
fn nobody_finishes_dune_gate_without_bringing_people_home() {
    let content = evening::content("dune_gate");
    let airport = &content.airport;
    let goal = content.calendar.as_ref().expect("it has a calendar").goal;
    let comes_home = |id: &str| {
        let code = |flight: &&String| airport.flights.iter().position(|it| it.code == **flight);
        let flights = airport.contracts.iter().filter(|it| it.id == id).flat_map(|it| &it.flights);
        flights.filter_map(|flight| code(&flight)).any(|flight| {
            content.comes_home(u8::try_from(flight).expect("an airport has few flights"))
        })
    };
    let away = airport.contracts.iter().filter(|it| !comes_home(&it.id)).count();
    assert!(away < goal, "{away} contracts leave, {goal} are the goal");
}
