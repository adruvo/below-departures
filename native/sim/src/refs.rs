//! Flights, stands and halls are numbers while an airport is open. This is the one place that knows
//! where such numbers are kept, so that a save can be checked against the airport it belongs to.

use crate::bag::Bag;
use crate::campaign::Books;
use crate::cause::{Damage, Fault, Spot, Verdict};
use crate::command::Command;
use crate::grid::Cell;
use crate::part::{Config, PartSpec};
use crate::report::Report;
use crate::rule::Condition;
use crate::tip::Tip;
use crate::trouble::Trouble;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) enum Ref {
    Flight(u8),
    Stand(u8),
    Hall(u8),
    Cell(Cell),
}

/// Something that points to flights, stands, halls or cells of its airport.
pub(crate) trait Refs {
    /// Shows every one of them, whatever it is good for.
    fn refs(&self, see: &mut impl FnMut(Ref));
}

impl<T: Refs> Refs for Vec<T> {
    fn refs(&self, see: &mut impl FnMut(Ref)) {
        self.iter().for_each(|one| one.refs(see));
    }
}

impl<T: Refs> Refs for Option<T> {
    fn refs(&self, see: &mut impl FnMut(Ref)) {
        self.iter().for_each(|one| one.refs(see));
    }
}

impl<T: Refs> Refs for Box<T> {
    fn refs(&self, see: &mut impl FnMut(Ref)) {
        (**self).refs(see);
    }
}

impl Refs for Cell {
    fn refs(&self, see: &mut impl FnMut(Ref)) {
        see(Ref::Cell(*self));
    }
}

impl Refs for PartSpec {
    fn refs(&self, see: &mut impl FnMut(Ref)) {
        self.cell.refs(see);
        self.config.refs(see);
    }
}

impl Refs for Config {
    fn refs(&self, see: &mut impl FnMut(Ref)) {
        match self {
            Config::Rule(rule) => match &rule.condition {
                Condition::Flight { flights } => see_flights(flights, see),
                Condition::Gate { gates } => gates.iter().for_each(|gate| see(Ref::Stand(*gate))),
                _ => {}
            },
            Config::Partner(cell) => cell.refs(see),
            Config::None | Config::First(_) | Config::Fixed(_) | Config::Lead(_) => {}
        }
    }
}

impl Refs for Command {
    fn refs(&self, see: &mut impl FnMut(Ref)) {
        match self {
            Command::Edit { remove, place } => {
                remove.refs(see);
                place.refs(see);
            }
            Command::Configure { cell, config } => {
                cell.refs(see);
                config.refs(see);
            }
            Command::MoveFlight { flight, stand } => {
                see(Ref::Flight(*flight));
                see(Ref::Stand(*stand));
            }
            _ => {}
        }
    }
}

impl Refs for Bag {
    fn refs(&self, see: &mut impl FnMut(Ref)) {
        see(Ref::Flight(self.flight));
        see(Ref::Hall(self.source));
        self.harm.map(|harm| harm.cell).refs(see);
        self.held.map(|held| held.cell).refs(see);
        self.waits.refs(see);
        self.mistake.refs(see);
        self.trace.refs(see);
    }
}

impl Refs for Spot {
    fn refs(&self, see: &mut impl FnMut(Ref)) {
        self.cell.refs(see);
        self.flight.iter().for_each(|flight| see(Ref::Flight(*flight)));
    }
}

impl Refs for Fault {
    fn refs(&self, see: &mut impl FnMut(Ref)) {
        self.cell.refs(see);
        see_flights(&self.flights, see);
        self.halls.iter().for_each(|hall| see(Ref::Hall(*hall)));
        self.gate.iter().chain(&self.other).for_each(|gate| see(Ref::Stand(*gate)));
        see_signs(&self.also, see);
    }
}

impl Refs for Verdict {
    fn refs(&self, see: &mut impl FnMut(Ref)) {
        self.place.refs(see);
        see_flights(&self.flights, see);
        self.halls.iter().for_each(|hall| see(Ref::Hall(*hall)));
        self.gate.iter().chain(&self.other).for_each(|gate| see(Ref::Stand(*gate)));
        see_signs(&self.also, see);
    }
}

impl Refs for Damage {
    fn refs(&self, see: &mut impl FnMut(Ref)) {
        self.why.refs(see);
    }
}

impl Refs for Tip {
    fn refs(&self, see: &mut impl FnMut(Ref)) {
        match self {
            Tip::Loss { damage } => damage.refs(see),
            Tip::Medal { quiet, .. } => quiet.map(|quiet| quiet.cell).refs(see),
        }
    }
}

impl Refs for Report {
    fn refs(&self, see: &mut impl FnMut(Ref)) {
        self.flights.iter().for_each(|report| see(Ref::Flight(report.flight)));
        self.slowest.map(|(cell, _)| cell).refs(see);
        self.damages.refs(see);
        self.tip.refs(see);
        self.contracts.iter().for_each(|report| report.wish.refs(see));
    }
}

impl Refs for Books {
    fn refs(&self, see: &mut impl FnMut(Ref)) {
        self.today.damages.refs(see);
        self.report.refs(see);
    }
}

impl Refs for Trouble {
    fn refs(&self, see: &mut impl FnMut(Ref)) {
        match self {
            Trouble::GateChange { flight, from, to } => {
                see(Ref::Flight(*flight));
                see(Ref::Stand(*from));
                see(Ref::Stand(*to));
            }
            Trouble::Strike { hall, .. } => see(Ref::Hall(*hall)),
            Trouble::Team { flight, .. } => see(Ref::Flight(*flight)),
            Trouble::Fog { .. } | Trouble::Motor { .. } => {}
        }
    }
}

fn see_flights(flights: &[u8], see: &mut impl FnMut(Ref)) {
    flights.iter().for_each(|flight| see(Ref::Flight(*flight)));
}

fn see_signs(signs: &[(u8, Cell)], see: &mut impl FnMut(Ref)) {
    for (flight, cell) in signs {
        see(Ref::Flight(*flight));
        cell.refs(see);
    }
}
