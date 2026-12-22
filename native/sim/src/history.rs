//! Undo and redo: every change of the floor plan leaves the command that takes it back.

use crate::command::Command;

/// Steps that can be taken back.
const DEPTH: usize = 200;

#[derive(Clone, Debug, Default)]
pub struct History {
    undo: Vec<Command>,
    redo: Vec<Command>,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Direction {
    /// A new change by the player.
    Forward,
    Undo,
    Redo,
}

impl History {
    pub fn peek(&self, direction: Direction) -> Option<&Command> {
        match direction {
            Direction::Undo => self.undo.last(),
            Direction::Redo => self.redo.last(),
            Direction::Forward => None,
        }
    }

    /// Stores what takes back the change that was just made.
    pub fn record(&mut self, direction: Direction, inverse: Command) {
        match direction {
            Direction::Forward => {
                self.redo.clear();
                self.undo.push(inverse);
            }
            Direction::Undo => {
                self.undo.pop();
                self.redo.push(inverse);
            }
            Direction::Redo => {
                self.redo.pop();
                self.undo.push(inverse);
            }
        }
        if self.undo.len() > DEPTH {
            self.undo.remove(0);
        }
    }

    pub fn can(&self, direction: Direction) -> bool {
        self.peek(direction).is_some()
    }
}
