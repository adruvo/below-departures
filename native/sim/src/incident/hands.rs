//! What a person on shift does with their own hands: ten bags carried to a gate, a belt that runs twice as
//! fast, a goose that sits down.

use crate::bag::{Bag, BagId, Nature, Screening};
use crate::grid::Cell;
use crate::incident::Effect;
use crate::line::LineId;
use crate::units::TILE;
use crate::world::World;

/// A gate or a hall can be pointed at from so many fields away.
const REACH: i16 = 2;

/// Bags that one pair of hands takes, all of one flight and from one line.
pub(super) struct Armful {
    pub flight: u8,
    line: LineId,
    pub bags: Vec<BagId>,
}

impl World {
    /// The bags around `cell` that somebody could bring to their gate by `until`: those of the flight that is
    /// nearest, at most so many. `None` when there are none.
    pub(super) fn armful(&self, cell: Cell, most: usize, until: u32) -> Option<Armful> {
        let line = self.line_at(cell)?;
        let belt = self.network.line(line);
        let here = belt.lanes.iter().find(|lane| lane.cell == cell)?.start + TILE / 2;
        let mut near: Vec<(i32, BagId)> =
            belt.fronts().map(|(item, front)| ((front - here).abs(), item.bag)).collect();
        near.retain(|(_, bag)| self.can_carry(self.bags.get(*bag), until));
        near.sort_unstable();
        let flight = self.bags.get(near.first()?.1).flight;
        let bags = near.into_iter().map(|(_, bag)| bag);
        let bags = bags.filter(|bag| self.bags.get(*bag).flight == flight).take(most);
        Some(Armful { flight, line, bags: bags.collect() })
    }

    /// Nobody carries a bag around security, to a gate that is shut or before its plane is there.
    fn can_carry(&self, bag: &Bag, until: u32) -> bool {
        let is_sealed = self.content.bag(bag.kind).nature == Nature::Sealed;
        let is_clean = !self.content.airport.security || is_sealed;
        let flight = self.flights.get(bag.flight);
        !bag.is_box()
            && (is_clean || bag.screening == Screening::Cleared)
            && (flight.open..flight.close).contains(&until)
    }

    /// Off the belt and into the hands.
    pub(super) fn lift_off(&mut self, cell: Cell, most: usize, until: u32) -> Vec<Bag> {
        let Some(armful) = self.armful(cell, most, until) else { return Vec::new() };
        let line = self.network.line_mut(armful.line);
        for bag in &armful.bags {
            if let Some(index) = line.items().iter().position(|item| item.bag == *bag) {
                line.remove(index);
            }
        }
        armful.bags.into_iter().map(|bag| self.bags.remove(bag)).collect()
    }

    /// Bags in somebody's hands.
    pub(crate) fn in_hands(&self) -> impl Iterator<Item = &Bag> {
        self.effects.iter().flat_map(|active| match &active.effect {
            Effect::Carry { bags, .. } => &bags[..],
            _ => &[],
        })
    }

    /// Those whose carrier is at the gate now.
    pub(crate) fn hand_over(&mut self) -> Vec<BagId> {
        let now = self.flights.now;
        let mut brought = Vec::new();
        for active in &mut self.effects {
            if let Effect::Carry { bags, until, .. } = &mut active.effect
                && now >= *until
            {
                brought.append(bags);
            }
        }
        brought.into_iter().map(|bag| self.bags.insert(bag)).collect()
    }

    /// The lines that run twice as fast.
    pub(crate) fn rushed_lines(&self) -> Vec<LineId> {
        let now = self.flights.now;
        let rushed = self.effects.iter().filter_map(|active| match active.effect {
            Effect::Rush { cell, until } if now < until => self.line_at(cell),
            _ => None,
        });
        rushed.collect()
    }

    /// The lines that take nothing of the power here.
    pub(crate) fn spared_lines(&self) -> Vec<LineId> {
        let now = self.flights.now;
        let spared = self.effects.iter().filter_map(|active| match active.effect {
            Effect::Spare { cell, until } if now < until => self.line_at(cell),
            _ => None,
        });
        spared.collect()
    }

    /// Where somebody sits, with the line below them.
    pub(super) fn sat_on(&self) -> impl Iterator<Item = (LineId, Cell)> {
        self.effects.iter().filter_map(|active| match active.effect {
            Effect::Sit { cell, until } if self.flights.now < until => {
                Some((self.line_at(cell)?, cell))
            }
            _ => None,
        })
    }

    /// The gate or the hall that is meant with a field beside it.
    pub(super) fn opening_near(openings: &[crate::content::Opening], cell: Cell) -> Option<u8> {
        let far = |at: Cell| (at.x - cell.x).abs().max((at.y - cell.y).abs());
        let near = openings.iter().enumerate().map(|(id, opening)| (far(opening.cell), id as u8));
        near.filter(|(far, _)| *far <= REACH).min().map(|(_, id)| id)
    }
}
