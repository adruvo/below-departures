//! Wishes that each bag fulfils or breaks on its own, by its record alone.

use super::{Breach, Slip, Wish};
use crate::bag::Bag;
use crate::grid::Cell;
use crate::trace::{Boxed, Trace};
use crate::units::{TICKS_PER_SECOND, seconds};

/// How a bag stands to the wish of its contract while it is below.
pub(super) enum State {
    /// It can still go either way.
    Open,
    /// Whatever comes now, it has done what was wished.
    Kept,
    /// Nothing can mend it.
    Broken(Breach),
}

/// Where and when a bag got into its plane, and what else has to be known of that plane.
#[derive(Clone, Copy)]
pub(crate) struct Boarding {
    pub gate: Cell,
    pub now: u32,
    /// Whether a belt leads over any of the windows.
    pub has_glass: bool,
}

/// `open` is the tick at which the gate of the bag opens.
pub(super) fn state(wish: &Wish, bag: &Bag, trace: &Trace, open: u32, now: u32) -> State {
    let done = |is_done: bool| if is_done { State::Kept } else { State::Open };
    let broken = |breach: Option<Breach>| match breach {
        Some(breach) => State::Broken(breach.of(bag)),
        None => State::Open,
    };
    match wish {
        Wish::Window {} => done(trace.window.is_some()),
        Wish::Show { .. } => done(trace.shown.is_some()),
        Wish::Lap {} => done(trace.lap.is_some()),
        Wish::Ride { fields } => done(trace.longest_ride >= Some(*fields)),
        Wish::ShortHops { fields } => {
            let far = trace.longest_ride.zip(trace.far_from).filter(|(far, _)| far > fields);
            broken(
                far.map(|(far, from)| Breach::new(Slip::LongRide, from.cell, from.at).count(far)),
            )
        }
        Wish::Nap { seconds: least, .. } => {
            done(trace.warmest.is_some_and(|rest| rest.ticks() >= seconds(*least)))
        }
        Wish::Walk {} => {
            let ran = trace.ran.map(|mark| Breach::new(Slip::Ran, mark.cell, mark.at));
            let rode = trace.ride.map(|mark| Breach::new(Slip::Carted, mark.cell, mark.at));
            broken(ran.into_iter().chain(rode).min_by_key(Breach::order))
        }
        Wish::KidGloves { pushes } => {
            let again = trace.pushed.get(*pushes as usize);
            let again = again.map(|mark| Breach::new(Slip::PushedAgain, mark.cell, mark.at));
            let fell = trace.dropped.map(|mark| Breach::new(Slip::Dropped, mark.cell, mark.at));
            broken(again.into_iter().chain(fell).min_by_key(Breach::order))
        }
        Wish::Upstairs {} => broken(trace.sank.filter(|mark| mark.at < open).map(|mark| {
            let early = (open - mark.at).div_ceil(TICKS_PER_SECOND);
            Breach::new(Slip::DownEarly, mark.cell, mark.at).count(early)
        })),
        Wish::NeverStill { seconds: most } => {
            broken(trace.longest.filter(|rest| rest.ticks() > seconds(*most)).map(|rest| {
                let breach = Breach::new(Slip::Stood, rest.cell, rest.since + seconds(*most));
                Breach { spot: rest.why, ..breach.count(rest.ticks() / TICKS_PER_SECOND) }
            }))
        }
        Wish::Boxed { seconds: most } => match trace.boxed {
            Some(Boxed { mark, .. }) if mark.at > bag.born + seconds(*most) => {
                let late = (mark.at - bag.born) / TICKS_PER_SECOND;
                broken(Some(Breach::new(Slip::BoxedLate, mark.cell, mark.at).count(late)))
            }
            boxed => done(boxed.is_some()),
        },
        Wish::Loose {} => {
            let boxed = trace.boxed.map(|boxed| boxed.mark);
            broken(boxed.map(|mark| Breach::new(Slip::InABox, mark.cell, mark.at)))
        }
        Wish::Unseen {} => {
            broken(trace.window.map(|mark| Breach::new(Slip::Seen, mark.cell, mark.at)))
        }
        Wish::OwnCart {} => {
            broken(trace.company.map(|mark| Breach::new(Slip::Company, mark.cell, mark.at)))
        }
        Wish::Apart { .. } => {
            broken(trace.met.map(|mark| Breach::new(Slip::Shared, mark.cell, mark.at)))
        }
        Wish::Prompt { seconds: most } => {
            let late = trace.down.map(|down| down.at + seconds(*most));
            broken(late.filter(|late| *late < now).map(|late| why_late(trace, late, now)))
        }
        _ => State::Open,
    }
}

/// A bag got into its plane without having done what was wished.
pub(super) fn missing(wish: &Wish, bag: &Bag, trace: &Trace, at: Boarding) -> Option<Breach> {
    let here = |slip: Slip| Breach::new(slip, at.gate, at.now);
    let breach = match wish {
        Wish::Window {} => here(if at.has_glass { Slip::OffGlass } else { Slip::NoGlass }),
        Wish::Show { .. } => match trace.window {
            Some(mark) => Breach { cell: mark.cell, ..here(Slip::OffShow) },
            None => here(if at.has_glass { Slip::OffGlass } else { Slip::NoGlass }),
        },
        Wish::Boxed { .. } | Wish::Full { .. } if trace.boxed.is_none() => here(Slip::Unboxed),
        Wish::Ride { .. } => match trace.longest_ride {
            Some(fields) => here(Slip::ShortRide).count(fields),
            None => here(Slip::NoCart),
        },
        // Whoever walks has no cart of their own.
        Wish::OwnCart {} if trace.ride.is_none() => here(Slip::NoCart),
        Wish::Lap {} => match trace.aboard {
            Some(mark) => Breach { cell: mark.cell, ..here(Slip::HalfRound) },
            None => here(Slip::NoLoop),
        },
        Wish::Nap { .. } => match trace.warmest {
            Some(rest) => {
                let slept = rest.ticks() / TICKS_PER_SECOND;
                Breach { cell: rest.cell, ..here(Slip::ShortNap) }.count(slept)
            }
            None => here(Slip::NoNap),
        },
        _ => return None,
    };
    Some(breach.of(bag))
}

/// When it would have been in time without the longest stop, that stop is why. Else it is the way
/// as a whole, and nobody can point to a place.
fn why_late(trace: &Trace, late: u32, now: u32) -> Breach {
    let under_way = trace.down.map_or(0, |down| (now - down.at) / TICKS_PER_SECOND);
    let over = now - late;
    match trace.longest.filter(|rest| rest.ticks() >= over) {
        Some(rest) => {
            Breach { spot: rest.why, ..Breach::new(Slip::HeldUp, rest.cell, late).count(under_way) }
        }
        None => {
            let place = trace.lines.last().map_or(Cell::default(), |line| line.0);
            Breach::new(Slip::LongWay, place, late).count(under_way)
        }
    }
}
