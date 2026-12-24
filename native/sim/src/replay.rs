//! A run as its seed and its commands. Small enough for a bug report, exact enough for a test.

use std::sync::Arc;

use serde::{Deserialize, Serialize};

use crate::command::{Command, CommandError};
use crate::content::Content;
use crate::world::{Time, World};

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct Logged {
    pub clock: u32,
    pub command: Command,
}

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct Replay {
    pub airport: String,
    /// See [`Content::edition`].
    pub edition: u32,
    pub seed: u64,
    pub commands: Vec<Logged>,
    /// Tick the recording ends at.
    pub end: u32,
}

#[derive(Clone, Debug, PartialEq, Eq)]
pub enum ReplayError {
    WrongAirport,
    /// The command at this index did not work: the rules changed since the recording.
    Refused(usize, CommandError),
    /// The day ended before the command at this index was due.
    OutOfTime(usize),
}

impl Replay {
    pub fn run(&self, content: Arc<Content>) -> Result<World, ReplayError> {
        if content.airport.id != self.airport {
            return Err(ReplayError::WrongAirport);
        }
        let mut world = World::new(content, self.seed);
        world.catch_up(&self.commands)?;
        world.run_until(self.end);
        Ok(world)
    }
}

impl World {
    /// Gives every order at its time.
    pub fn catch_up(&mut self, orders: &[Logged]) -> Result<(), ReplayError> {
        for (index, logged) in orders.iter().enumerate() {
            self.run_until(logged.clock);
            if self.clock != logged.clock {
                return Err(ReplayError::OutOfTime(index));
            }
            self.apply(logged.command.clone())
                .map_err(|error| ReplayError::Refused(index, error))?;
        }
        Ok(())
    }

    /// Lets the day run without anybody watching, to a tick or to its evening.
    pub fn run_until(&mut self, clock: u32) {
        while self.clock < clock && self.time == Time::Day {
            self.step();
            self.drain_events();
            self.drain_motions();
        }
    }

    /// The first day, from the empty hall. Later on `commands` holds only what was ordered since the
    /// last morning: played with [`World::catch_up`] on the airport of that morning they give the
    /// same day again.
    pub fn replay(&self) -> Replay {
        Replay {
            airport: self.content.airport.id.clone(),
            edition: self.content.edition(),
            seed: self.seed,
            commands: self.log.clone(),
            end: self.clock,
        }
    }
}
