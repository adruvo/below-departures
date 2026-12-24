//! The schedule of the day: the same empty hall, the same flights and the same money for everybody
//! in the world, made from the date. Whoever has the most in the till in the evening is ahead.

use std::sync::Arc;

use crate::content::Content;
use crate::scenario::DAILY;
use crate::share::pack;
use crate::world::World;

impl World {
    /// An airport in another way than a career. What chance has decided about it decides its days too.
    pub fn played(content: &Content, scenario: &str, deal: u64) -> Option<Self> {
        Some(Self::new(Arc::new(content.dealt(scenario, deal)?), deal))
    }

    pub fn daily(content: &Content, date: u32) -> Self {
        Self::played(content, DAILY, date.into()).expect("the content was checked")
    }

    /// How it was played, for others to look at. See [`crate::scenario::judge`].
    pub fn plan(&self) -> Vec<u8> {
        pack(&self.replay())
    }
}
