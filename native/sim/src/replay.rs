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
        for (index, logged) in self.commands.iter().enumerate() {
            world.run_until(logged.clock);
            if world.clock != logged.clock {
                return Err(ReplayError::OutOfTime(index));
            }
            world
                .apply(logged.command.clone())
                .map_err(|error| ReplayError::Refused(index, error))?;
        }
        world.run_until(self.end);
        Ok(world)
    }
}

impl World {
    /// Lets the day run without anybody watching, to a tick or to its evening.
    pub fn run_until(&mut self, clock: u32) {
        while self.clock < clock && self.time == Time::Day {
            self.step();
            self.drain_events();
            self.drain_motions();
        }
    }

    pub fn replay(&self) -> Replay {
        Replay {
            airport: self.content.airport.id.clone(),
            seed: self.seed,
            commands: self.log.clone(),
            end: self.clock,
        }
    }
}
