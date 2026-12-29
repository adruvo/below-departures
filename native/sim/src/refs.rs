//! Flights, stands, halls, land and unlocks are numbers while an airport is open. This is the one place
//! that knows where such numbers are kept, so that a save can be checked against the airport it
//! belongs to, and get other numbers when the airport has changed.

use crate::bag::Bag;
use crate::books::Books;
use crate::cause::{Advice, Damage, Fault, Spot, Verdict};
use crate::command::Command;
use crate::content::Numbers;
use crate::flight::FlightState;
use crate::grid::Cell;
use crate::hold::Until;
use crate::incident::{Active, Effect};
use crate::part::{Config, PartKind, PartSpec};
use crate::replay::Logged;
use crate::report::{FlightReport, Report};
use crate::rule::Condition;
use crate::tip::Tip;

#[derive(Debug, PartialEq, Eq)]
pub(crate) enum Ref<'a> {
    Flight(&'a mut u8),
    Stand(&'a mut u8),
    Hall(&'a mut u8),
    Parcel(&'a mut usize),
    Unlock(&'a mut usize),
    Cell(Cell),
}

/// Something that points to flights, stands, halls or cells of its airport.
pub(crate) trait Refs {
    /// Shows every one of them, whatever it is good for. `see` may write another number, and says
    /// whether the thing still exists. Lists drop what does not. The answer is false when nothing
    /// is left that means anything.
    fn refs(&mut self, see: &mut impl FnMut(Ref) -> bool) -> bool;
}

impl<T: Refs> Refs for Vec<T> {
    fn refs(&mut self, see: &mut impl FnMut(Ref) -> bool) -> bool {
        self.retain_mut(|one| one.refs(see));
        true
    }
}

impl<T: Refs> Refs for Option<T> {
    fn refs(&mut self, see: &mut impl FnMut(Ref) -> bool) -> bool {
        if self.as_mut().is_some_and(|one| !one.refs(see)) {
            *self = None;
        }
        true
    }
}

impl<T: Refs> Refs for Box<T> {
    fn refs(&mut self, see: &mut impl FnMut(Ref) -> bool) -> bool {
        (**self).refs(see)
    }
}

impl Refs for Cell {
    fn refs(&mut self, see: &mut impl FnMut(Ref) -> bool) -> bool {
        see(Ref::Cell(*self))
    }
}

impl Refs for PartSpec {
    fn refs(&mut self, see: &mut impl FnMut(Ref) -> bool) -> bool {
        let is_there = self.cell.refs(see);
        let has_its_opening = match &mut self.config {
            Config::Fixed(stand) if self.kind == PartKind::Chute => see(Ref::Stand(stand)),
            Config::Fixed(hall) => see(Ref::Hall(hall)),
            config => config.refs(see),
        };
        is_there && has_its_opening
    }
}

impl Refs for Config {
    /// A rule about nobody is no rule.
    fn refs(&mut self, see: &mut impl FnMut(Ref) -> bool) -> bool {
        let means_something = match self {
            Config::Rule(rule) => match &mut rule.condition {
                Condition::Flight { flights } => see_all(flights, flight, see),
                Condition::Gate { gates } => see_all(gates, stand, see),
                _ => true,
            },
            Config::Partner(cell) => return cell.refs(see),
            Config::Hold(Until::Field(cell)) => cell.refs(see),
            Config::Hold(Until::Gate(gate)) => see(stand(gate)),
            Config::Hold(_) => true,
            Config::None
            | Config::First(_)
            | Config::Fixed(_)
            | Config::Lead(_)
            | Config::Order { .. } => true,
        };
        if !means_something {
            *self = Config::None;
        }
        true
    }
}

impl Refs for Command {
    fn refs(&mut self, see: &mut impl FnMut(Ref) -> bool) -> bool {
        match self {
            Command::Edit { remove, place } => remove.refs(see) && place.refs(see),
            Command::Configure { cell, config } => cell.refs(see) && config.refs(see),
            Command::MoveFlight { flight, stand } => {
                see(Ref::Flight(flight)) && see(Ref::Stand(stand))
            }
            Command::BuyParcel { parcel } => see(Ref::Parcel(parcel)),
            Command::Unlock { group } => see(Ref::Unlock(group)),
            Command::Decide { on, .. } => {
                let mut is_known = on.cell.is_none_or(|cell| see(Ref::Cell(cell)));
                is_known &= on.flight.as_mut().is_none_or(|flight| see(Ref::Flight(flight)));
                is_known && on.hall.as_mut().is_none_or(|hall| see(Ref::Hall(hall)))
            }
            _ => true,
        }
    }
}

impl Refs for Logged {
    fn refs(&mut self, see: &mut impl FnMut(Ref) -> bool) -> bool {
        self.command.refs(see)
    }
}

impl Refs for FlightState {
    fn refs(&mut self, see: &mut impl FnMut(Ref) -> bool) -> bool {
        see(Ref::Stand(&mut self.stand))
    }
}

impl Refs for Bag {
    fn refs(&mut self, see: &mut impl FnMut(Ref) -> bool) -> bool {
        let cells = [self.harm.map(|harm| harm.cell), self.held.map(|held| held.cell)];
        cells.into_iter().flatten().for_each(|cell| {
            see(Ref::Cell(cell));
        });
        self.waits.refs(see);
        self.mistake.refs(see);
        self.trace.refs(see);
        self.inside.refs(see);
        let knows_missed = self.missed.as_mut().is_none_or(|missed| see(Ref::Flight(missed)));
        knows_missed && see(Ref::Flight(&mut self.flight)) && see(Ref::Hall(&mut self.source))
    }
}

impl Refs for Spot {
    fn refs(&mut self, see: &mut impl FnMut(Ref) -> bool) -> bool {
        see_one(&mut self.flight, flight, see);
        self.cell.refs(see)
    }
}

impl Refs for Fault {
    fn refs(&mut self, see: &mut impl FnMut(Ref) -> bool) -> bool {
        see_all(&mut self.halls, hall, see);
        see_one(&mut self.gate, stand, see);
        see_one(&mut self.other, stand, see);
        see_signs(&mut self.also, see);
        self.cell.refs(see) && see_all(&mut self.flights, flight, see)
    }
}

impl Refs for Verdict {
    fn refs(&mut self, see: &mut impl FnMut(Ref) -> bool) -> bool {
        see_all(&mut self.halls, hall, see);
        see_one(&mut self.gate, stand, see);
        see_one(&mut self.other, stand, see);
        see_signs(&mut self.also, see);
        self.place.refs(see) && see_all(&mut self.flights, flight, see)
    }
}

impl Refs for Damage {
    fn refs(&mut self, see: &mut impl FnMut(Ref) -> bool) -> bool {
        self.why.refs(see)
    }
}

impl Refs for Tip {
    fn refs(&mut self, see: &mut impl FnMut(Ref) -> bool) -> bool {
        match self {
            Tip::Loss { damage, proof, .. } => {
                proof.idle = proof.idle.filter(|cell| see(Ref::Cell(*cell)));
                proof.traffic.before = proof.traffic.before.filter(|cell| see(Ref::Cell(*cell)));
                damage.refs(see)
            }
            Tip::Medal { quiet, .. } => quiet.is_none_or(|quiet| see(Ref::Cell(quiet.cell))),
        }
    }
}

impl Refs for Advice {
    fn refs(&mut self, see: &mut impl FnMut(Ref) -> bool) -> bool {
        see(Ref::Cell(self.place))
    }
}

impl Refs for FlightReport {
    fn refs(&mut self, see: &mut impl FnMut(Ref) -> bool) -> bool {
        see(Ref::Flight(&mut self.flight))
    }
}

impl Refs for Report {
    fn refs(&mut self, see: &mut impl FnMut(Ref) -> bool) -> bool {
        if self.slowest.is_some_and(|(cell, _)| !see(Ref::Cell(cell))) {
            self.slowest = None;
        }
        self.contracts.iter_mut().for_each(|report| {
            report.wish.refs(see);
        });
        self.flights.refs(see)
            && self.damages.refs(see)
            && self.tip.refs(see)
            && self.advice.refs(see)
    }
}

impl Refs for Books {
    fn refs(&mut self, see: &mut impl FnMut(Ref) -> bool) -> bool {
        self.groups.retain_mut(|group| see(Ref::Unlock(group)));
        self.today.damages.refs(see) && self.report.refs(see)
    }
}

impl Refs for Active {
    fn refs(&mut self, see: &mut impl FnMut(Ref) -> bool) -> bool {
        match &mut self.effect {
            Effect::OtherGate { flight, from, to } => {
                see(Ref::Flight(flight)) && see(Ref::Stand(from)) && see(Ref::Stand(to))
            }
            Effect::CloseDesks { hall, .. } => see(Ref::Hall(hall)),
            Effect::Crowd { flight, .. }
            | Effect::Bring { flight, .. }
            | Effect::Later { flight: Some(flight), .. } => see(Ref::Flight(flight)),
            // Whoever carries them has them, whatever became of the belt.
            Effect::Carry { flight, bags, .. } => bags.refs(see) && see(Ref::Flight(flight)),
            Effect::Rush { cell, .. } | Effect::Sit { cell, .. } | Effect::Spare { cell, .. } => {
                cell.refs(see)
            }
            Effect::Fewer { flight, .. } | Effect::Sooner { flight, .. } => {
                see(Ref::Flight(flight))
            }
            Effect::StopBelt { cell: belt, .. } => {
                if belt.as_mut().is_some_and(|cell| !see(Ref::Cell(*cell))) {
                    *belt = None;
                }
                true
            }
            Effect::Power { .. }
            | Effect::CloseRoad { .. }
            | Effect::Later { flight: None, .. }
            | Effect::Money { .. }
            | Effect::Stamps { .. }
            | Effect::Flag { .. } => true,
        }
    }
}

impl Numbers {
    /// Gives a thing its number of today. False when it is gone.
    pub(crate) fn give(&self, one: Ref) -> bool {
        match one {
            Ref::Flight(number) => renumber(number, &self.flights),
            Ref::Stand(number) => renumber(number, &self.stands),
            Ref::Hall(number) => renumber(number, &self.halls),
            Ref::Parcel(number) => renumber(number, &self.parcels),
            Ref::Unlock(number) => renumber(number, &self.unlocks),
            Ref::Cell(_) => true,
        }
    }
}

fn renumber<T: Copy>(number: &mut T, today: &[Option<T>]) -> bool
where
    usize: TryFrom<T>,
{
    let place = usize::try_from(*number).ok();
    let now = place.and_then(|place| today.get(place).copied().flatten());
    if let Some(now) = now {
        *number = now;
    }
    now.is_some()
}

type Pointer = fn(&mut u8) -> Ref<'_>;

fn flight(number: &mut u8) -> Ref<'_> {
    Ref::Flight(number)
}

fn stand(number: &mut u8) -> Ref<'_> {
    Ref::Stand(number)
}

fn hall(number: &mut u8) -> Ref<'_> {
    Ref::Hall(number)
}

/// Lists of numbers are sorted, before and after. False when all of them are gone.
fn see_all(list: &mut Vec<u8>, what: Pointer, see: &mut impl FnMut(Ref) -> bool) -> bool {
    let was_empty = list.is_empty();
    let was_sorted = list.is_sorted();
    list.retain_mut(|one| see(what(one)));
    if was_sorted {
        list.sort_unstable();
    }
    was_empty || !list.is_empty()
}

fn see_one(one: &mut Option<u8>, what: Pointer, see: &mut impl FnMut(Ref) -> bool) {
    if one.as_mut().is_some_and(|one| !see(what(one))) {
        *one = None;
    }
}

fn see_signs(signs: &mut Vec<(u8, Cell)>, see: &mut impl FnMut(Ref) -> bool) {
    signs.retain_mut(|(flight, cell)| see(Ref::Flight(flight)) && see(Ref::Cell(*cell)));
}
