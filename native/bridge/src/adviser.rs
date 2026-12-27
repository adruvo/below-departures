//! Tries what could have saved the bags of the day, next to the game: a dozen days take longer than a
//! picture may.

use std::sync::mpsc::{Receiver, TryRecvError, channel};
use std::thread;

use godot::prelude::*;
use sim::cause::Advice;

use crate::SimWorld;

/// `think` when the day is over, then ask `is_done` until it says so.
#[derive(GodotClass)]
#[class(init, base = RefCounted)]
struct Adviser {
    answer: Option<Receiver<Option<Advice>>>,
}

#[godot_api]
impl Adviser {
    /// Starts to try. Whatever it still thought about is forgotten.
    #[func]
    fn think(&mut self, sim: Gd<SimWorld>) {
        let world = sim.bind().world().clone();
        let (tell, answer) = channel();
        self.answer = Some(answer);
        thread::spawn(move || {
            // Nobody listens any more when the airport was left.
            let _ = tell.send(world.seek_advice());
        });
    }

    #[func]
    fn is_thinking(&self) -> bool {
        self.answer.is_some()
    }

    /// Whether the report has its advice now, or never will. Writes it down.
    #[func]
    fn is_done(&mut self, mut sim: Gd<SimWorld>) -> bool {
        match self.answer.as_ref().map(Receiver::try_recv) {
            Some(Err(TryRecvError::Empty)) => return false,
            Some(Ok(Some(advice))) => sim.bind_mut().world_mut().keep_advice(advice),
            _ => {}
        }
        self.answer = None;
        true
    }
}
