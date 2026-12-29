//! The evening after the goal: everybody who was ever a guest comes home, and nobody else flies.

use crate::evening::diary::{Diary, Played};
use crate::evening::{Calendar, Evening};
use crate::world::World;

impl World {
    /// The last evening of all, once everybody it is about can come.
    pub(super) fn epilogue_of<'a>(&self, calendar: &'a Calendar) -> Option<&'a Evening> {
        let can_come = |id: &String| {
            let needs = self.base.contract(id).and_then(|contract| contract.needs.as_ref());
            !self.books.has_fulfilled(id) && needs.is_none_or(|work| self.has_work(work))
        };
        calendar
            .epilogue
            .as_ref()
            .filter(|card| self.books.finished && card.letter.contracts.iter().all(can_come))
    }

    /// Nobody asks whether they may: they are on their way already.
    pub(super) fn come_home(&mut self, calendar: &Calendar, mut diary: Diary, card: &Evening) {
        self.invite(calendar, &mut diary, &[], Some(card));
        self.books.offers.clear();
        diary.tonight = Some(Played { card: card.id.clone(), ..Played::default() });
        for contract in &card.letter.contracts {
            self.books.welcome(contract);
            diary.write_down(contract, true);
        }
        self.books.diary = Some(diary);
        self.take_content();
    }
}
