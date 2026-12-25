//! Boards of the Model Room: opening one, its numbers, and machines on it as codes.

use std::sync::Arc;

use godot::prelude::*;
use sim::content::Content;
use sim::share::Shared;

use crate::convert::to_dictionary;
use crate::{SimWorld, code};

#[godot_api(secondary)]
impl SimWorld {
    /// Like `read_content`, but for a board of `content/boards`. It is ready to be played: `begin` with
    /// the seed 0 follows. Returns what is wrong, or "".
    #[func]
    fn read_board(&mut self, board: GString, text: Callable) -> GString {
        let text = |path: &str| {
            let text = text.call(&[GString::from(path).to_variant()]);
            text.try_to::<GString>().unwrap_or_default().to_string()
        };
        match Content::read_board(&board.to_string(), text) {
            Ok(content) => {
                self.content = Some(Arc::new(content));
                GString::new()
            }
            Err(problem) => GString::from(problem.as_str()),
        }
    }

    /// What there is to do and what counts in the way this is played: see `sim::scenario::Ruleset`.
    #[func]
    fn rules(&self) -> VarDictionary {
        to_dictionary(&self.world().content.play.rules)
    }

    /// The numbers of the scenario in its order, as they are now. Empty while its goal is missed.
    #[func]
    fn scores(&self) -> PackedInt32Array {
        let scores = self.world().scores().unwrap_or_default();
        scores.into_iter().map(|score| score as i32).collect()
    }

    /// Price of the machine and the fields under it, before anybody has opened the board.
    #[func]
    fn size_of_machine(&self) -> Vector2i {
        let (price, room) = self.world().machine_size();
        Vector2i::new(price as i32, room as i32)
    }

    /// The machine as a code that `lay` understands. The same machine has the same code.
    #[func]
    fn solution(&self) -> GString {
        GString::from(self.world().solution().encode().as_str())
    }

    /// Puts the machine of a code in the place of what stands here. Returns why not, or "".
    #[func]
    fn lay(&mut self, solution: GString) -> GString {
        let Ok(shared) = Shared::decode(&solution.to_string()) else {
            return GString::from("not_offered");
        };
        match self.guarded(|world| world.lay(shared)) {
            Some(answer) => code(answer),
            None => GString::from("broken"),
        }
    }

    /// Fields that differ from the machine that stood here in the beginning.
    #[func]
    fn changes(&self) -> i64 {
        i64::from(self.world().changes())
    }
}
