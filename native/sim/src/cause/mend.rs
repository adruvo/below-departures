//! What it takes to mend a mistake, beyond the place where it is: whether the belt on the other side
//! leads there, which other signs are wrong as well, and which gate the bags get to anyway.

use std::cmp::Reverse;
use std::collections::{BTreeSet, BinaryHeap};

use super::Cause;
use super::map::Map;
use super::parts::side_fault;
use super::state::{End, FAR, Phase, Screen, State, Who};
use crate::grid::Cell;
use crate::line::LineEnd;
use crate::part::{OUT_FRONT, PartId, PartSpec};
use crate::world::{Time, World};

impl Map<'_> {
    /// Nothing takes the bags at the side of this sign. It only has to be turned to the other side
    /// when a belt to their gate begins there, not when some other one passes by.
    pub(super) fn open_side(&self, spec: &PartSpec, near: &[Near]) -> Cause {
        let cause = side_fault(&self.world.layout, spec);
        let (slot, side) = spec.exit_side();
        let leads_there = || {
            let port = spec.exits().into_iter().find(|port| port.slot == slot)?;
            let part = self.world.layout.part_at(port.cell.step(side.back()))?;
            let mut lines = part.lines.iter().map(|line| *line as usize);
            Some(lines.any(|line| {
                near.get(line).is_some_and(|near| near.is_close(true))
                    && self.before[line].is_empty()
            }))
        };
        match cause {
            Cause::WrongWay if leads_there() != Some(true) => Cause::NoSideBelt,
            _ => cause,
        }
    }

    /// Signs that have to let these bags out as well, once the one at `cell` is right.
    pub(super) fn also_wrong(&self, who: Who, cause: Cause, cell: Cell) -> Vec<(u8, Cell)> {
        let goes_out = match cause {
            Cause::SentAway => false,
            Cause::NoExit | Cause::NoRule => true,
            _ => return Vec::new(),
        };
        let layout = &self.world.layout;
        let Some(sign) = layout.at(cell).filter(|part| self.spec(*part).kind.has_rule()) else {
            return Vec::new();
        };
        let start = if goes_out {
            self.lane(sign, self.spec(sign).exit_side().0)
        } else {
            self.ring_of.get(&sign).copied().or_else(|| self.lane(sign, OUT_FRONT))
        };
        let gate = self.world.content.airport.stands[usize::from(who.stand)].cell;
        let near = self.leading_to(who, gate);
        let mut also = Vec::new();
        let mut here = start.filter(|spot| near[*spot].is_close(false));
        // Every step is nearer to the gate than the one before.
        while let Some(spot) = here {
            let ways = self.ways(spot).into_iter().filter(|(next, _)| near[*next] < near[spot]);
            let ways = ways.map(|(next, part)| {
                let wrong = part.filter(|_| !self.leads(part, who, spot, next));
                let there =
                    Near { signs: near[next].signs + u32::from(wrong.is_some()), ..near[next] };
                (there, next, wrong)
            });
            let best = ways.min_by_key(|(near, next, _)| (*near, *next));
            let Some((_, next, wrong)) = best else { break };
            if let Some(part) = wrong
                && self.lane(part, self.spec(part).exit_side().0) == Some(next)
            {
                also.push((who.flight, self.spec(part).cell));
            }
            here = Some(next);
        }
        also
    }

    /// The one gate that bags get to instead of their own, when their plane could stand there.
    pub(super) fn other_gate(&self, who: Who, lost: &[(State, Option<End>)]) -> Option<u8> {
        let mut gates: Vec<u8> = lost
            .iter()
            .filter_map(|(state, end)| match end {
                Some(End::Gate(gate)) if self.may_board(who, state.screen) => Some(*gate),
                _ => None,
            })
            .collect();
        gates.sort_unstable();
        gates.dedup();
        let [gate] = gates[..] else { return None };
        let world = self.world;
        let is_free = world.check_move(who.flight, gate).is_ok()
            || (world.time == Time::Day && world.flights.fits(who.flight, gate));
        is_free.then_some(gate)
    }

    /// Per place, how far it is from there to the gate of somebody.
    pub(super) fn leading_to(&self, who: Who, gate: Cell) -> Vec<Near> {
        let mut near = vec![Near::NEVER; self.before.len()];
        let chute = self.world.layout.at(gate).map(LineEnd::Node);
        let lines = self.world.network.iter().filter(|(_, line)| Some(line.end) == chute);
        let mut open: BinaryHeap<Reverse<(Near, usize)>> =
            lines.map(|(id, _)| Reverse((Near::default(), id as usize))).collect();
        open.iter().for_each(|Reverse((_, spot))| near[*spot] = Near::default());
        while let Some(Reverse((here, spot))) = open.pop() {
            if near[spot] < here {
                continue;
            }
            for before in &self.before[spot] {
                let mut ways = self.ways(*before).into_iter().filter(|(next, _)| *next == spot);
                let is_led = ways.any(|(next, part)| self.leads(part, who, *before, next));
                let there = Near { signs: here.signs + u32::from(!is_led), belts: here.belts + 1 };
                if there < near[*before] {
                    near[*before] = there;
                    open.push(Reverse((there, *before)));
                }
            }
        }
        near
    }

    /// Whether bags that were read and may board go from `spot` to `next` as the signs are now.
    pub(super) fn leads(&self, part: Option<PartId>, who: Who, spot: usize, next: usize) -> bool {
        let Some(part) = part.filter(|part| self.spec(*part).kind.has_rule()) else { return true };
        let state = State { spot, read: true, phase: Phase::Open, screen: Screen::Cleared };
        let is_side = self.lane(part, self.spec(part).exit_side().0) == Some(next);
        self.answer(part, who, state).yes == is_side
    }
}

/// How far a gate is: signs that would have to say something else, then belts.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Default)]
pub(super) struct Near {
    pub(super) signs: u32,
    belts: u32,
}

impl Near {
    pub(super) const NEVER: Near = Near { signs: FAR, belts: FAR };

    /// Whether there is a way at all, or one on which every sign is right.
    pub(super) fn is_close(self, is_enough: bool) -> bool {
        if is_enough { self.signs == 0 } else { self != Near::NEVER }
    }
}

impl World {
    /// Gates that belts lead to from every opening the bags of a flight come from, whatever the
    /// signs on the way say.
    pub(crate) fn led_gates(&self, flight: u8) -> Vec<u8> {
        let map = Map::new(self);
        let arrivals = self.flights.get(flight).arrivals.iter();
        let sources: BTreeSet<u8> = arrivals.map(|bag| bag.source).collect();
        let is_led = |stand: &u8| {
            let gate = self.content.airport.stands[usize::from(*stand)].cell;
            sources.iter().all(|source| {
                let (kind, priority, flagged) = (None, None, None);
                let who = Who { flight, source: *source, stand: *stand, kind, priority, flagged };
                let first = self.source_line(usize::from(*source)) as usize;
                map.leading_to(who, gate).get(first).is_some_and(|near| near.is_close(false))
            })
        };
        (0..self.content.airport.stands.len() as u8).filter(is_led).collect()
    }
}
