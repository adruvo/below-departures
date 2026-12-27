//! What somebody wants who asks again: the same kind of wish never comes twice within a few evenings.

use crate::content::Content;
use crate::evening::Calendar;
use crate::evening::diary::{Diary, Turn};
use crate::world::World;

impl World {
    /// What those want who write tonight: whoever asks again takes another wish when somebody has just asked
    /// for the first one.
    pub(super) fn choose_wishes(
        &self,
        calendar: &Calendar,
        diary: &mut Diary,
        content: &Content,
        coming: &[&str],
    ) {
        let day = self.books.day;
        let is_new = |id: &&&str| diary.letters_of(id) < 2;
        let (new, back): (Vec<&str>, Vec<&str>) = coming.iter().partition(is_new);
        for id in new {
            let people = calendar.letter_of(id).filter(|_| calendar.is_crossroads(id));
            let people = people.into_iter().flat_map(|letter| &letter.people);
            let own = content.contract(id).and_then(|contract| contract.wish.as_ref());
            let own = own.filter(|_| !calendar.is_crossroads(id));
            let wishes = people.map(|person| &person.wish).chain(own);
            diary.told.extend(wishes.map(|wish| (day, wish.clone())));
        }
        for id in back {
            let Some(again) = calendar.again.get(id) else { continue };
            let is_free = |turn: &Option<Turn>| {
                again.wish_at(*turn).is_some_and(|wish| !diary.has_heard(day, wish))
            };
            let turn = [None, Some(Turn::Other)].into_iter().find(is_free);
            let turn = turn.unwrap_or(Some(Turn::Plain));
            let wish = again.wish_at(turn).cloned();
            diary.told.extend(wish.map(|wish| (day, wish)));
            match turn {
                Some(turn) => diary.turns.insert(id.to_owned(), turn),
                None => diary.turns.remove(id),
            };
        }
    }
}
