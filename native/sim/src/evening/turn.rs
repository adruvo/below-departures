//! The airport on the evening after a letter: other people fly, some have left, and the floor may have ropes.

use std::sync::Arc;

use crate::books::Signed;
use crate::content::Content;
use crate::part::PartKind;
use crate::save::LoadError;
use crate::world::World;

impl World {
    /// The same machine with the `content` of tonight. The flights of `leaving` end and count as fulfilled for
    /// good, those of `new` are on the board tomorrow, and `parts` are for sale from now on. What stands on roped ground is paid back.
    pub fn turn_to(
        &self,
        content: Arc<Content>,
        leaving: &[&str],
        new: &[&str],
        parts: &[PartKind],
    ) -> Result<Self, LoadError> {
        let mut save = self.save();
        save.incidents.clear();
        save.effects.clear();
        // Read from the same files, and yet it is not the airport that was saved: see `World::load`.
        save.revision = content.revision().wrapping_add(1);
        let books = &mut save.books;
        for signed in books.signed.iter().filter(|signed| leaving.contains(&&*signed.contract)) {
            if signed.stamped {
                books.stamped_before.insert(signed.contract.clone());
            }
        }
        books.signed.retain(|signed| !leaving.contains(&&*signed.contract));
        for contract in new {
            let stamped = books.stamped_before.remove(*contract);
            books.signed.push(Signed::new(contract, stamped));
        }
        let mut world = Self::load(content, save)?;
        let there = Arc::clone(&world.content);
        parts.iter().for_each(|part| world.books.receive(&there, *part));
        world.prepare_day();
        world.books.offers.clear();
        Ok(world)
    }
}
