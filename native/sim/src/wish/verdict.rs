//! How a wish that was missed is told: what happened, to which bag, where and when. There is one
//! [`Slip`] out of a closed list, and a sentence for each. What cannot be proven is left out.

use serde::{Deserialize, Serialize};

use crate::bag::{Bag, BagKind};
use crate::cause::Spot;
use crate::grid::Cell;
use crate::refs::{Ref, Refs};

#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Slip {
    /// It took another way, and no window has a belt at all / some have one.
    NoGlass,
    OffGlass,
    /// It was on a fast belt / on a cart.
    Ran,
    Carted,
    /// Only so many bags were in when the time after the first one was over.
    Scattered,
    /// The second plane had its share so many seconds after the first / never.
    Behind,
    NeverFull,
    /// It never stood on a grate / stood there so many seconds at most.
    NoNap,
    ShortNap,
    /// So many seconds under way, and it stood here too long / it is the way itself.
    HeldUp,
    LongWay,
    /// Loaded when only so many percent of the first group were in.
    OutOfOrder,
    /// Loaded among the last although it is not of their kind.
    NotLast,
    /// Two of a kind in a row, so many percent of all.
    OutOfTurn,
    /// One push more than allowed / it fell.
    PushedAgain,
    Dropped,
    /// The hall drew so many percent of what it draws otherwise, and here the most.
    Loud,
    /// So much power for each bag, and here the most.
    Hungry,
    /// Something stands on the strip.
    BuiltOver,
    /// One belt carried so many percent.
    Crowded,
    /// It came down so many seconds before its gate opened.
    DownEarly,
    /// On one belt with a bag of the other contract.
    Shared,
    /// It was never on a loop / left it after less than one round.
    NoLoop,
    HalfRound,
    /// Never on a cart / so many fields at most.
    NoCart,
    ShortRide,
    /// On a cart with a bag of another flight.
    Company,
    /// A cart took it too far.
    LongRide,
    /// It stood for so many seconds.
    Stood,
    /// It passed a window.
    Seen,
    /// It came when so many of its plane were in the hall already.
    TooMany,
    /// The other plane had its first bag when only so many percent were in.
    Overtaken,
    /// The hall drew so much at once, and here the most.
    TooBright,
    /// It came with so many others and not with a whole team.
    LooseTeam,
    /// It moved while everything should have stood still.
    Stirred,
    /// It passed a window, at another hour.
    OffShow,
    /// It travelled in a box / without one.
    InABox,
    Unboxed,
    /// It lay open for so many seconds before.
    BoxedLate,
    /// One box too many closed with only so many bags in it.
    HalfEmpty,
}

impl Slip {
    pub const ALL: [Slip; 40] = [
        Slip::NoGlass,
        Slip::OffGlass,
        Slip::Ran,
        Slip::Carted,
        Slip::Scattered,
        Slip::Behind,
        Slip::NeverFull,
        Slip::NoNap,
        Slip::ShortNap,
        Slip::HeldUp,
        Slip::LongWay,
        Slip::OutOfOrder,
        Slip::NotLast,
        Slip::OutOfTurn,
        Slip::PushedAgain,
        Slip::Dropped,
        Slip::Loud,
        Slip::Hungry,
        Slip::BuiltOver,
        Slip::Crowded,
        Slip::DownEarly,
        Slip::Shared,
        Slip::NoLoop,
        Slip::HalfRound,
        Slip::NoCart,
        Slip::ShortRide,
        Slip::Company,
        Slip::LongRide,
        Slip::Stood,
        Slip::Seen,
        Slip::TooMany,
        Slip::Overtaken,
        Slip::TooBright,
        Slip::LooseTeam,
        Slip::Stirred,
        Slip::OffShow,
        Slip::InABox,
        Slip::Unboxed,
        Slip::BoxedLate,
        Slip::HalfEmpty,
    ];
}

/// The bag it happened to, as its label says it.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct Who {
    pub serial: u32,
    pub kind: BagKind,
    pub flight: u8,
}

impl From<&Bag> for Who {
    fn from(bag: &Bag) -> Self {
        Self { serial: bag.serial, kind: bag.kind, flight: bag.home() }
    }
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct Breach {
    pub slip: Slip,
    /// Where it happened.
    pub cell: Cell,
    /// Tick of the day it was too late to mend.
    pub at: u32,
    /// Not there when it was the hall and not a bag.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub bag: Option<Who>,
    /// The number of the sentence, see [`Slip`]. 0 where there is none.
    pub count: u32,
    /// What held the bag up there, when that is known.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub spot: Option<Spot>,
}

impl Breach {
    pub(crate) fn new(slip: Slip, cell: Cell, at: u32) -> Self {
        Self { slip, cell, at, bag: None, count: 0, spot: None }
    }

    pub(crate) fn of(self, bag: &Bag) -> Self {
        Self { bag: Some(bag.into()), ..self }
    }

    pub(crate) fn count(self, count: u32) -> Self {
        Self { count, ..self }
    }

    /// The first one is told. Of two in the same tick it is the one with the lower number.
    pub(crate) fn order(&self) -> (u32, Option<u32>, Slip) {
        (self.at, self.bag.map(|bag| bag.serial), self.slip)
    }
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Outcome {
    Kept,
    Broken,
    /// Too many bags stayed below to say anything: the percent comes first.
    TooFew,
}

/// A line of the report below the contract it belongs to.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct WishReport {
    pub outcome: Outcome,
    /// So many of so many did what was wished.
    pub kept: u32,
    pub of: u32,
    /// The first bag that did not.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub first: Option<Breach>,
}

impl Refs for Breach {
    fn refs(&mut self, see: &mut impl FnMut(Ref) -> bool) -> bool {
        self.spot.refs(see);
        self.cell.refs(see) && self.bag.as_mut().is_none_or(|bag| see(Ref::Flight(&mut bag.flight)))
    }
}

impl Refs for WishReport {
    fn refs(&mut self, see: &mut impl FnMut(Ref) -> bool) -> bool {
        self.first.refs(see)
    }
}
