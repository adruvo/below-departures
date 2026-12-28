//! What the answer to the diggers of Dune Gate is worth: the same machines, both roads.
//! `cargo run --release -p prover --example roads`, and `-- why` names what went wrong

use std::path::Path;
use std::sync::Arc;

use prover::machine::{self, Idea};
use prover::{asked, bot};
use sim::Command;
use sim::content::Content;
use sim::incident::Target;
use sim::world::World;

const QUESTION: &str = "which_road";

fn main() {
    let read = |path: &str| {
        let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../content");
        std::fs::read_to_string(root.join(path)).expect("content files exist")
    };
    for count in [7, 9, 13] {
        let mut content = Content::read("dune_gate", read).expect("content is valid");
        let airport = &mut content.airport;
        airport.money = 10_000_000;
        airport.troubles = None;
        airport.parcels.iter_mut().for_each(|parcel| parcel.cost = 0);
        airport.signed =
            airport.contracts.iter().take(count).map(|contract| contract.id.clone()).collect();
        airport.parts.extend(airport.unlocks.iter().flat_map(|unlock| unlock.parts.clone()));
        let when = airport.incidents.get_mut(QUESTION).and_then(|one| one.when.as_mut());
        let when = when.expect("the diggers ask");
        (when.card, when.day) = (None, 1);
        let world = World::new(Arc::new(content), 1);
        for idea in [Idea::Carts, Idea::Isles] {
            for (index, place) in machine::sketches(&world, idea).into_iter().enumerate() {
                let mut night = world.clone();
                if night.apply(bot::rebuild(&night, place)).is_err() {
                    continue;
                }
                let told: Vec<String> = [100, 130]
                    .into_iter()
                    .flat_map(|percent| ["west", "east"].map(|choice| (percent, choice)))
                    .map(|(percent, choice)| {
                        let mut day = asked::with_bags(&night, percent);
                        let (incident, choice) = (QUESTION.to_owned(), choice.to_owned());
                        let on = Target::default();
                        day.apply(Command::Decide { incident, choice, on }).expect("it asks");
                        bot::run_day(&mut day);
                        let report = day.report().expect("the day is over");
                        if std::env::args().count() > 1 {
                            for damage in report.damages.iter().take(3) {
                                println!("  {percent} {} {:?}", damage.bags, damage.why);
                            }
                        }
                        format!("{} {} of {}", percent, report.delivered, report.planned)
                    })
                    .collect();
                println!("{count} {idea:?} {index}: {}", told.join(", "));
            }
        }
    }
}
