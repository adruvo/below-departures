//! A bug that stops the rules in the middle of a step leaves an airport behind that nobody may go on
//! with, least of all write it over the last good save. From then on it only stands there.

use std::panic::{AssertUnwindSafe, catch_unwind};

use godot::prelude::*;
use sim::world::World;

use crate::SimWorld;

impl SimWorld {
    /// Lets the airport change, unless it has broken down before. `None` when it has now.
    pub(crate) fn guarded<T>(&mut self, change: impl FnOnce(&mut World) -> T) -> Option<T> {
        if self.failure.is_some() {
            return None;
        }
        let world = self.world_mut();
        match catch_unwind(AssertUnwindSafe(|| change(world))) {
            Ok(answer) => Some(answer),
            Err(panic) => {
                let text = panic.downcast_ref::<String>().cloned();
                let text = text.or_else(|| panic.downcast_ref::<&str>().map(|text| (*text).into()));
                self.failure = Some(text.unwrap_or_else(|| "it does not say why".into()));
                None
            }
        }
    }
}

#[godot_api(secondary)]
impl SimWorld {
    /// Why the airport stands still for good, "" while all is well.
    #[func]
    fn failure(&self) -> GString {
        self.failure.as_deref().map(GString::from).unwrap_or_default()
    }

    /// Stops it as a bug would, for tests of what the game does then.
    #[func]
    fn break_down(&mut self) {
        self.guarded(|world| panic!("told to break down on day {}", world.books.day));
    }
}
