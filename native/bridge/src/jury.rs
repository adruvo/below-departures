//! Plays the plans of strangers again, next to the game: a day takes longer than a picture may.

use std::sync::mpsc::{Receiver, TryRecvError, channel};
use std::thread;

use godot::prelude::*;
use sim::scenario::judge;

use crate::SimWorld;

/// The day is still being played.
const THINKING: i64 = -2;
/// Nobody can have played it like this.
const REFUSED: i64 = -1;

/// Looks at one day after another. `hear` a plan, then ask for the `verdict` until there is one.
#[derive(GodotClass)]
#[class(init, base = RefCounted)]
struct Jury {
    answer: Option<Receiver<Option<Vec<u32>>>>,
}

#[godot_api]
impl Jury {
    #[constant]
    const THINKING: i64 = THINKING;
    #[constant]
    const REFUSED: i64 = REFUSED;

    /// Starts to play a plan. `sim` has read the airport, see `SimWorld::deal` for the others.
    #[func]
    fn hear(&mut self, sim: Gd<SimWorld>, scenario: GString, deal: i64, plan: PackedByteArray) {
        let content = sim.bind().content.clone().expect("call read_content first");
        let (tell, answer) = channel();
        self.answer = Some(answer);
        let (plan, scenario) = (plan.to_vec(), scenario.to_string());
        thread::spawn(move || {
            // Nobody listens any more when the page was closed.
            let _ = tell.send(judge(&content, &scenario, deal as u64, &plan));
        });
    }

    /// A score of the scenario by its place in the list, REFUSED or THINKING. Said once.
    #[func]
    fn verdict(&mut self, #[opt(default = 0)] score: i64) -> i64 {
        match self.answer.as_ref().map(Receiver::try_recv) {
            Some(Ok(scores)) => {
                let wanted = scores.and_then(|scores| scores.get(score as usize).copied());
                wanted.map_or(REFUSED, i64::from)
            }
            Some(Err(TryRecvError::Empty)) => THINKING,
            Some(Err(TryRecvError::Disconnected)) | None => REFUSED,
        }
    }
}
