//! Bags and the store that owns them. Lines, trays and queues only hold ids.

use serde::{Deserialize, Serialize};

use crate::cause::{Fault, Waits};
use crate::event::Loss;
use crate::grid::Cell;
use crate::trace::Trace;
use crate::units::BOX_LENGTH;

pub type BagId = u32;

/// Shapes a player can tell apart from far away. Lengths come from `content/bags.json`.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum BagKind {
    Cabin,
    Trolley,
    Duffel,
    Box,
    Instrument,
    Pram,
    Skis,
    PetCrate,
    Pouch,
    WetBox,
}

impl BagKind {
    pub const ALL: [BagKind; 10] = [
        BagKind::Cabin,
        BagKind::Trolley,
        BagKind::Duffel,
        BagKind::Box,
        BagKind::Instrument,
        BagKind::Pram,
        BagKind::Skis,
        BagKind::PetCrate,
        BagKind::Pouch,
        BagKind::WetBox,
    ];

    pub const fn index(self) -> usize {
        self as usize
    }
}

/// The one thing about a kind that a machine has to respect. Given in `content/bags.json`.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize, Default)]
#[serde(rename_all = "snake_case")]
pub enum Nature {
    #[default]
    Plain,
    /// Does not fit on trays and slows down a top speed belt with curves.
    Long,
    /// Does not fit into an early store.
    Wide,
    /// Breaks when it drops: off a tray, down a spiral.
    Fragile,
    /// Loses patience when it stands in the cold.
    Alive,
    /// Needs no screening. A scanner cannot see into it, and nobody may open it.
    Sealed,
    /// The second push by an arm is one too many.
    Soft,
    /// A box full of bags: on no tray, in no rack, in no tower.
    Bulky,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Screening {
    /// The airport has no security, or the bag did not get there yet.
    Unscreened,
    Suspicious,
    Cleared,
}

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct Bag {
    /// Unique for the whole run. Ids are reused, serials are not.
    pub serial: u32,
    pub kind: BagKind,
    pub flight: u8,
    /// The plane it missed, once a desk gave it a tag for another one.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub missed: Option<u8>,
    /// Which check-in hall it came from. It goes back there when its belt is removed.
    pub source: u8,
    pub read: bool,
    pub priority: bool,
    pub screening: Screening,
    /// Decided when the bag is checked in, hidden from the player until a scanner sees it.
    pub flagged: bool,
    /// Tick of the day it came down from check-in.
    pub born: u32,
    /// Length on the belt, spacing included.
    pub length: i32,
    /// One of a football team, which all look the same.
    #[serde(default, skip_serializing_if = "is_false")]
    pub team: bool,
    /// Has a ribbon: somebody asks for this one, see [`crate::incident::Effect::Bring`].
    #[serde(default, skip_serializing_if = "is_false")]
    pub marked: bool,
    /// How often an arm pushed it. Only soft bags mind.
    #[serde(default, skip_serializing_if = "is_zero")]
    pub pushes: u8,
    /// In foil it neither breaks nor bursts, and no scanner sees into it.
    #[serde(default, skip_serializing_if = "is_false")]
    pub wrapped: bool,
    /// Ticks it stood in the cold. Only counted for bags that are alive.
    #[serde(default, skip_serializing_if = "is_no_time")]
    pub cold: u32,
    /// What spoiled it on the way. It travels on, but its owner will not be pleased.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub harm: Option<Harm>,
    /// The last rack or tower it waited in for its gate.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub held: Option<Held>,
    /// What held it up on its way.
    #[serde(default, skip_serializing_if = "Waits::is_none")]
    pub waits: Waits,
    /// The mistake in the plan that kept it from its plane, as it was when the plane closed.
    /// Whatever is mended later comes too late for this one.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub mistake: Option<Box<Fault>>,
    /// Its record, kept only when its airline has a wish.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub trace: Option<Box<Trace>>,
    /// The bags in it, when this is a box. They travel as one until it is opened.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub inside: Vec<Bag>,
}

/// A bag that waits for its gate in a rack or tower, or did.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct Held {
    pub cell: Cell,
    /// Tick of the day it was let go, `None` while it is inside.
    pub left: Option<u32>,
}

/// Something spoiled a bag.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct Harm {
    pub reason: Loss,
    pub cell: Cell,
    /// Tick of the day.
    pub at: u32,
}

impl Bag {
    /// Whether a scanner sends the bag to the second look. It sees nothing but lead in a sealed
    /// one, however often it looks.
    pub(crate) fn raises_alarm(&self, nature: Nature) -> bool {
        let is_hidden = self.flagged || self.wrapped;
        nature == Nature::Sealed || (is_hidden && self.screening != Screening::Cleared)
    }

    /// The flight it was checked in for. That one counts it, whatever its tag says now.
    pub fn home(&self) -> u8 {
        self.missed.unwrap_or(self.flight)
    }

    /// A bag as it comes from the desk: unread, unscreened, in one piece.
    pub fn new(kind: BagKind, flight: u8, source: u8, length: i32) -> Self {
        Self {
            serial: 0,
            kind,
            flight,
            missed: None,
            source,
            read: false,
            priority: false,
            screening: Screening::Unscreened,
            flagged: false,
            born: 0,
            length,
            team: false,
            marked: false,
            wrapped: false,
            pushes: 0,
            cold: 0,
            harm: None,
            held: None,
            waits: Waits::default(),
            mistake: None,
            trace: None,
            inside: Vec::new(),
        }
    }

    /// One box around bags of one flight.
    pub(crate) fn packed(inside: Vec<Bag>) -> Self {
        let first = &inside[0];
        let outside = Self {
            serial: first.serial,
            read: true,
            screening: Screening::Cleared,
            born: first.born,
            trace: first.trace.is_some().then(Box::default),
            ..Self::new(first.kind, first.flight, first.source, BOX_LENGTH)
        };
        Self { inside, ..outside }
    }

    pub fn is_box(&self) -> bool {
        !self.inside.is_empty()
    }

    /// How many bags this is.
    pub fn count(&self) -> u32 {
        self.inside.len().max(1) as u32
    }

    /// The bags out of a box, each with what they went through together. A bag stays as it is.
    pub(crate) fn unpacked(mut self) -> Vec<Bag> {
        if !self.is_box() {
            return vec![self];
        }
        let mut bags = std::mem::take(&mut self.inside);
        let many = bags.len() as u64;
        for bag in &mut bags {
            bag.waits = self.waits.clone();
            bag.mistake.clone_from(&self.mistake);
            if let (Some(own), Some(shared)) = (&mut bag.trace, &self.trace) {
                own.go_on(shared, many);
            }
        }
        bags
    }
}

fn is_false(value: &bool) -> bool {
    !*value
}

fn is_zero(value: &u8) -> bool {
    *value == 0
}

fn is_no_time(value: &u32) -> bool {
    *value == 0
}

/// Slab of bags. Freed ids are used again, newest first.
#[derive(Clone, Debug, Default)]
pub struct Bags {
    slots: Vec<Option<Bag>>,
    free: Vec<BagId>,
    next_serial: u32,
}

impl Bags {
    pub fn with_next_serial(next_serial: u32) -> Self {
        Self { next_serial, ..Self::default() }
    }

    /// Stores a bag under a fresh serial.
    pub fn check_in(&mut self, mut bag: Bag) -> BagId {
        bag.serial = self.next_serial;
        self.next_serial += 1;
        self.insert(bag)
    }

    /// Stores a bag that already has a serial (loading a save).
    pub fn insert(&mut self, bag: Bag) -> BagId {
        if let Some(id) = self.free.pop() {
            self.slots[id as usize] = Some(bag);
            return id;
        }
        self.slots.push(Some(bag));
        self.slots.len() as BagId - 1
    }

    pub fn remove(&mut self, id: BagId) -> Bag {
        let bag = self.slots[id as usize].take().expect("a bag leaves the airport once");
        self.free.push(id);
        bag
    }

    pub fn get(&self, id: BagId) -> &Bag {
        self.slots[id as usize].as_ref().expect("ids on belts are alive")
    }

    pub fn get_mut(&mut self, id: BagId) -> &mut Bag {
        self.slots[id as usize].as_mut().expect("ids on belts are alive")
    }

    pub fn len(&self) -> usize {
        self.slots.len() - self.free.len()
    }

    /// All bags, those in boxes one by one.
    pub fn count(&self) -> u32 {
        self.slots.iter().flatten().map(Bag::count).sum()
    }

    pub fn is_empty(&self) -> bool {
        self.len() == 0
    }

    /// Highest id in use plus one.
    pub fn capacity(&self) -> usize {
        self.slots.len()
    }

    pub fn next_serial(&self) -> u32 {
        self.next_serial
    }

    pub fn ids(&self) -> impl Iterator<Item = BagId> {
        self.slots.iter().enumerate().filter(|(_, slot)| slot.is_some()).map(|(id, _)| id as BagId)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn ids_are_reused_and_serials_are_not() {
        let mut bags = Bags::default();
        let first = bags.check_in(Bag::new(BagKind::Cabin, 0, 0, 800));
        let second = bags.check_in(Bag::new(BagKind::Box, 0, 0, 800));
        assert_eq!((bags.get(first).serial, bags.get(second).serial), (0, 1));
        bags.remove(first);
        let third = bags.check_in(Bag::new(BagKind::Skis, 0, 0, 800));
        assert_eq!(third, first);
        assert_eq!(bags.get(third).serial, 2);
        assert_eq!(bags.len(), 2);
        assert_eq!(bags.ids().count(), 2);
    }
}
