//! What an engineer takes along from one airport to the next.

use serde::{Deserialize, Serialize};

use crate::books::works::WorkDef;
use crate::command::CommandError;
use crate::world::{Time, World};

/// At most this many gifts, each kind once.
pub const GIFTS: usize = 2;

/// What an engineer takes along from the airport before.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Gift {
    Stamp,
    /// The cheapest piece of land that is for sale.
    Land,
    /// The building work that the new airport names as its head start.
    Work,
}

impl World {
    pub(crate) fn check_gift(&self, gift: Gift) -> Result<(), CommandError> {
        let books = &self.books;
        if self.clock > 0 || self.time != Time::Night || books.day > 1 {
            return Err(CommandError::NotNow);
        }
        if books.gifts.len() >= GIFTS || books.gifts.contains(&gift) {
            return Err(CommandError::NotOffered);
        }
        let exists = match gift {
            Gift::Stamp => true,
            Gift::Land => self.cheapest_land().is_some(),
            Gift::Work => self.head_start().is_some(),
        };
        if exists { Ok(()) } else { Err(CommandError::NothingThere) }
    }

    /// Something is paid here to be taken along to the next airport.
    pub(crate) fn check_pack(&self, gift: Gift) -> Result<(), CommandError> {
        let books = &self.books;
        if self.time != Time::Night || !books.finished {
            return Err(CommandError::NotNow);
        }
        let cost = self.content.airport.farewell.get(&gift).ok_or(CommandError::NothingThere)?;
        if books.packed.len() >= GIFTS || books.packed.contains(&gift) {
            return Err(CommandError::NotOffered);
        }
        if *cost > books.money { Err(CommandError::TooExpensive) } else { Ok(()) }
    }

    pub(crate) fn pack(&mut self, gift: Gift) {
        self.books.money -= self.content.airport.farewell[&gift];
        self.books.packed.push(gift);
    }

    fn head_start(&self) -> Option<&WorkDef> {
        let id = self.content.airport.head_start.as_ref()?;
        let is_open = |id: &str| !self.has_work(id) && self.chosen_instead(id).is_none();
        self.content.work(id).filter(|work| is_open(&work.id))
    }

    pub(crate) fn take_gift(&mut self, gift: Gift) {
        match gift {
            Gift::Stamp => self.books.stamps += 1,
            Gift::Land => {
                if let Some(parcel) = self.cheapest_land() {
                    self.layout.own_parcel(parcel);
                }
            }
            Gift::Work => {
                let work = self.head_start().map(|work| (work.id.clone(), work.gives));
                if let Some((id, gives)) = work {
                    self.finish_work(&id, gives);
                }
            }
        }
        self.books.gifts.push(gift);
    }

    fn cheapest_land(&self) -> Option<usize> {
        let parcels = self.content.airport.parcels.iter().enumerate();
        let for_sale = parcels.filter(|(id, _)| !self.layout.owns_parcel(*id));
        for_sale.min_by_key(|(id, parcel)| (parcel.cost, *id)).map(|(id, _)| id)
    }
}
