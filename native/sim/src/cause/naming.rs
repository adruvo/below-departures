//! Finds the first step from which a gate cannot be reached any more, and gives it a name.

use std::cmp::Reverse;
use std::collections::BinaryHeap;

use super::map::Map;
use super::parts::side_fault;
use super::state::{CLOSE, End, FAR, Phase, Screen, State, Who};
use super::walk::{Mistake, Walk};
use super::{Cause, Fault};
use crate::grid::Cell;
use crate::layout::Part;
use crate::line::{LineEnd, LineId, NO_LINE};
use crate::part::{PartId, PartKind};
use crate::rule::{Condition, Rule};
use crate::world::Time;

impl Map<'_> {
    /// Open signs on the way of bags that get home all the same.
    pub(super) fn spares(&self, who: Who) -> Vec<Fault> {
        let is_open = |part: &Part| {
            part.spec.kind.has_rule() && part.lines[part.spec.exit_side().0] == NO_LINE
        };
        if !self.world.layout.iter().any(|(_, part)| is_open(part)) {
            return Vec::new();
        }
        let walk = Walk::new(self, who, self.start(who));
        let signs = walk.states.iter().flat_map(|(state, _)| {
            let signs = self.deciders(state.spot).into_iter();
            signs.filter(|part| self.is_open_sign(*part, who, *state))
        });
        signs
            .map(|part| {
                let spec = self.spec(part);
                Fault {
                    cause: side_fault(&self.world.layout, spec),
                    cell: spec.cell,
                    flights: vec![who.flight],
                    halls: vec![who.source],
                    gate: Some(who.stand),
                    other: None,
                    partial: true,
                }
            })
            .collect()
    }

    /// The mistake on the way of these bags, if there is one.
    pub(super) fn follow(&self, who: Who) -> Option<Fault> {
        let world = self.world;
        let fault = |cause, cell, partial| {
            let (flights, halls) = (vec![who.flight], vec![who.source]);
            Some(Fault { cause, cell, flights, halls, gate: Some(who.stand), other: None, partial })
        };
        let opening = world.content.airport.sources[usize::from(who.source)].cell;
        let first = world.source_line(usize::from(who.source));
        let is_cut = world
            .network
            .get(first)
            .is_none_or(|line| line.end == LineEnd::Dead && line.lanes.len() == 1);
        if is_cut {
            return fault(Cause::HallCut, opening, false);
        }
        let gate = world.content.airport.stands[usize::from(who.stand)].cell;
        if !world.is_reachable(who.stand) {
            return fault(Cause::GateClosed, gate, false);
        }
        let walk = Walk::new(self, who, self.start(who));
        let Mistake { from, sign, partial } = walk.mistake()?;
        let lost = walk.behind(from);
        // A sign that sends some of the bags to another gate, while others find their own, or to a
        // place from which another sign would have to send them back.
        let is_farther = || {
            let near = self.leading_to(who, gate)[walk.states[from].0.spot];
            near.is_close(false) && !near.is_close(true)
        };
        let is_astray =
            strays(who, &lost) || sign.is_some_and(|(part, _)| !self.names(part) && is_farther());
        if let Some((part, last)) = sign
            && is_astray
            && self.spec(part).kind.has_rule()
            && !(self.names(part) && ends_at_counter(&lost))
        {
            let cause = self.sign_fault(part, who, walk.states[last].0);
            return fault(cause, self.spec(part).cell, partial);
        }
        // The exit of their gate was right, only nobody had named the gate yet.
        if let Some((part, last)) = sign
            && self.sign_fault(part, who, walk.states[last].0) == Cause::TooEarly
        {
            return fault(Cause::TooEarly, self.spec(part).cell, partial);
        }
        let (cause, cell) = self.name(who, &lost, gate);
        let other = if cause == Cause::GateCut { self.other_gate(who, &lost) } else { None };
        fault(cause, cell, partial).map(|fault| Fault { other, ..fault })
    }

    /// The one gate that bags get to instead of their own, when their plane could stand there.
    fn other_gate(&self, who: Who, lost: &[(State, Option<End>)]) -> Option<u8> {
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

    /// Where the belt of these bags passes the start of one that goes on to their gate and that
    /// nothing leads to. A diverter there sends each bag its own way.
    fn bend_beside(&self, lost: &[(State, Option<End>)], near: &[Near]) -> Option<Cell> {
        let on_way = |cell: Cell| {
            lost.iter().filter(|(state, _)| state.spot < self.lines).any(|(state, _)| {
                let line = self.world.network.line(state.spot as LineId);
                line.lanes
                    .iter()
                    .any(|lane| lane.cell == cell && self.spec(lane.part).kind.is_belt())
            })
        };
        let starts = self.loose_starts(near, false).into_iter().filter_map(|start| {
            let first = &self.world.layout.part_at(start)?.spec;
            Some(start.step(first.dir.back()))
        });
        starts.filter(|cell| on_way(*cell)).min()
    }

    /// Puts a name to bags that are in `lost` and do not get to their gate.
    pub(super) fn name(
        &self,
        who: Who,
        lost: &[(State, Option<End>)],
        gate: Cell,
    ) -> (Cause, Cell) {
        let near = self.leading_to(who, gate);
        let states = || lost.iter().map(|(state, _)| *state);
        // Somebody who names the flight on a sign means it.
        for state in states() {
            for part in self.deciders(state.spot) {
                if self.is_open_sign(part, who, state) {
                    let spec = self.spec(part);
                    return (side_fault(&self.world.layout, spec), spec.cell);
                }
            }
        }
        // The sign where the bags leave the last belt that leads to their gate.
        let ends_dead = lost.iter().any(|(_, end)| matches!(end, Some(End::Dead(_))));
        let is_named = |state: State| {
            let mut signs = self.deciders(state.spot).into_iter();
            signs.any(|part| {
                self.spec(part).rule().is_some_and(is_personal) && self.answer(part, who, state).yes
            })
        };
        // Somebody showed them a way, and it breaks off: no other sign is to blame.
        let is_broken_off = ends_dead && !strays(who, lost) && states().any(is_named);
        // A belt that breaks off right in front of the gate was the way there.
        let stops_short = lost
            .iter()
            .any(|(_, end)| matches!(end, Some(End::Dead(cell)) if distance(*cell, gate) <= CLOSE));
        let turned_off = |is_enough: bool| {
            let passed = states().filter(|_| !is_broken_off && !stops_short);
            let mut signs = passed.filter_map(|state| {
                let part = self.turn_off(who, state, &near, is_enough)?;
                let cause = self.sign_fault(part, who, state);
                // One that turns the flight off means well when the way behind it is broken.
                let means_well = cause == Cause::SentAway
                    && self.names(part)
                    && ((ends_dead && !strays(who, lost)) || ends_at_counter(lost));
                (!means_well).then_some((cause, part))
            });
            let (cause, part) = signs.next()?;
            // A sign before it does name the flight, but cannot read the bags.
            let unread = states().filter(|_| cause == Cause::NoExit).find_map(|state| {
                let signs = self.deciders(state.spot).into_iter();
                signs.filter(|part| self.sign_fault(*part, who, state) == Cause::NotRead).min()
            });
            Some(match unread {
                Some(part) => (Cause::NotRead, self.spec(part).cell),
                None => (cause, self.spec(part).cell),
            })
        };
        // Behind the hole a belt goes on to the gate, and all signs on it are right.
        let is_hole = ends_dead && !strays(who, lost) && !self.loose_starts(&near, true).is_empty();
        if let Some(cell) = self.dead_end(who, lost, &near, gate).filter(|_| is_hole) {
            return (Cause::DeadEnd, cell);
        }
        if let Some(sign) = turned_off(true) {
            return sign;
        }
        if let Some((state, _)) = lost.iter().find(|(_, end)| *end == Some(End::Gate(who.stand))) {
            return self.unscreened(state.screen, lost, gate);
        }
        // They ride past the gate for ever: the exit that leads there does not take them.
        let passed_by = |is_enough: bool| {
            let passed = states().filter(|_| !is_broken_off);
            passed
                .flat_map(|state| self.sides(state.spot).into_iter().map(move |way| (state, way)))
                .filter(|(_, (_, next))| near[*next].is_close(is_enough))
                .filter(|(state, (part, _))| !self.answer(*part, who, *state).yes)
                .min_by_key(|(state, (part, next))| {
                    let cause = self.sign_fault(*part, who, *state);
                    let is_about_bags = self.is_about_bags(*part);
                    let (is_taken, cell) = (self.is_taken(*part), self.spec(*part).cell);
                    (is_about_bags, cause != Cause::NotRead, near[*next], is_taken, cell)
                })
                .map(|(state, (part, _))| (self.sign_fault(part, who, state), self.spec(part).cell))
        };
        let open_ring = lost.iter().find_map(|(_, end)| match end {
            Some(End::OpenRing(cell)) => Some((Cause::OpenRing, *cell)),
            _ => None,
        });
        let dead_end = || self.dead_end(who, lost, &near, gate).map(|cell| (Cause::DeadEnd, cell));
        passed_by(true)
            .or(open_ring)
            .or_else(dead_end)
            .or_else(|| turned_off(false))
            .or_else(|| passed_by(false))
            .or_else(|| self.bend_beside(lost, &near).map(|cell| (Cause::TurnedAway, cell)))
            .unwrap_or((Cause::GateCut, gate))
    }

    /// The sign in front of a bag that takes it off the best way to its gate. `is_enough` leaves out
    /// those behind which another sign is wrong too.
    fn turn_off(&self, who: Who, state: State, near: &[Near], is_enough: bool) -> Option<PartId> {
        let best = self.ways(state.spot).iter().map(|(next, _)| near[*next]).min()?;
        if state.spot >= self.lines {
            // An exit takes them off the loop to where the gate is farther than from here.
            let takes = |way: &(PartId, usize)| self.answer(way.0, who, state).yes;
            let mut taken = self.sides(state.spot).into_iter().filter(takes);
            let sign = taken.find(|(_, next)| near[*next] > near[state.spot])?.0;
            return best.is_close(is_enough).then_some(sign);
        }
        let Some(LineEnd::Node(part)) =
            self.world.network.get(state.spot as LineId).map(|line| line.end)
        else {
            return None;
        };
        let (ways, _) = self.step(who, state);
        let mut chosen = ways.iter().filter(|(_, part)| part.is_some()).peekable();
        chosen.peek()?;
        let is_off = chosen.all(|(next, _)| near[next.spot].signs > best.signs);
        (is_off && best.is_close(is_enough) && self.spec(part).kind.has_rule()).then_some(part)
    }

    /// Of several belts that end, the one that ends next to where the way to the gate begins.
    pub(super) fn dead_end(
        &self,
        who: Who,
        lost: &[(State, Option<End>)],
        near: &[Near],
        gate: Cell,
    ) -> Option<Cell> {
        let mut goals = self.loose_starts(near, false);
        let is_begun = !goals.is_empty();
        goals.push(gate);
        let gap = |cell: Cell| goals.iter().map(|goal| distance(cell, *goal)).min().unwrap_or(FAR);
        let ends = lost.iter().filter_map(|(_, end)| match end {
            Some(End::Dead(cell)) => Some(*cell),
            _ => None,
        });
        let cell = ends.min_by_key(|cell| (gap(*cell), *cell))?;
        // Bags that nobody turned off run to the end of the main belt. That belt is fine.
        let passes_signs = |sent: bool| {
            lost.iter().any(|(state, _)| {
                self.deciders(state.spot).into_iter().any(|part| {
                    let is_sent = self.answer(part, who, *state).yes
                        && self.spec(part).rule().is_some_and(is_personal);
                    is_sent == sent
                })
            })
        };
        let is_meant = is_begun || gap(cell) <= CLOSE || passes_signs(true) || !passes_signs(false);
        is_meant.then_some(cell)
    }

    /// Whether a sign asks what a bag is or how late, not where it flies.
    pub(super) fn is_about_bags(&self, part: PartId) -> bool {
        self.spec(part).rule().is_some_and(|rule| !is_blank(rule) && !is_personal(rule))
    }

    /// Whether a sign is for certain flights or gates.
    fn names(&self, part: PartId) -> bool {
        self.spec(part).rule().is_some_and(is_personal)
    }

    /// Whether a sign already names somebody who flies today. Of two that lead to the same gate the
    /// other one is meant.
    pub(super) fn is_taken(&self, part: PartId) -> bool {
        let mut active = self.world.flights.active();
        match self.spec(part).rule().map(|rule| &rule.condition) {
            Some(Condition::Flight { flights }) => active.any(|(id, _)| flights.contains(&id)),
            Some(Condition::Gate { gates }) => active.any(|(_, f)| gates.contains(&f.stand)),
            _ => false,
        }
    }

    pub(super) fn unscreened(
        &self,
        screen: Screen,
        lost: &[(State, Option<End>)],
        gate: Cell,
    ) -> (Cause, Cell) {
        if screen != Screen::Suspicious {
            return (Cause::NotScreened, gate);
        }
        let scanner = lost.iter().flat_map(|(state, _)| self.scanners_before(state.spot)).min();
        (Cause::NoSecondLook, scanner.unwrap_or(gate))
    }

    /// The scanner whose bags come out on this line.
    pub(super) fn scanners_before(&self, spot: usize) -> Option<Cell> {
        let line = self.world.network.get(spot as LineId)?;
        let first = self.spec(line.lanes[0].part);
        matches!(first.kind, PartKind::Scanner | PartKind::BigScanner).then_some(first.cell)
    }

    pub(super) fn sign_fault(&self, part: PartId, who: Who, state: State) -> Cause {
        let spec = self.spec(part);
        if !spec.kind.has_rule() {
            return Cause::NoSecondLook;
        }
        let Some(rule) = spec.rule().filter(|rule| !is_blank(rule)) else {
            return Cause::NoRule;
        };
        let answer = self.ask(rule, who, state);
        if answer.yes {
            Cause::SentAway
        } else if !self.ask(rule, who, State { read: true, phase: Phase::Open, ..state }).yes {
            Cause::NoExit
        } else if state.read {
            // The gate was not on the board yet.
            Cause::TooEarly
        } else {
            Cause::NotRead
        }
    }

    pub(super) fn deciders(&self, spot: usize) -> Vec<PartId> {
        if spot >= self.lines {
            let tiles = &self.world.network.rings[spot - self.lines].tiles;
            let parts = tiles.iter().map(|tile| tile.part);
            return parts.filter(|part| self.spec(*part).kind.has_rule()).collect();
        }
        match self.world.network.get(spot as LineId).map(|line| line.end) {
            Some(LineEnd::Node(part)) if self.spec(part).kind == PartKind::Diverter => vec![part],
            _ => Vec::new(),
        }
    }

    /// Per place, how far it is from there to the gate of somebody.
    fn leading_to(&self, who: Who, gate: Cell) -> Vec<Near> {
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

    /// The sides of signs that bags pass at a place, with where they lead.
    fn sides(&self, spot: usize) -> Vec<(PartId, usize)> {
        let is_side = |part: PartId, next: usize| {
            let sign = self.spec(part);
            sign.kind.has_rule() && self.lane(part, sign.exit_side().0) == Some(next)
        };
        let ways = self.ways(spot).into_iter();
        ways.filter_map(|(next, part)| part.filter(|part| is_side(*part, next)).map(|p| (p, next)))
            .collect()
    }

    /// Where belts to the gate begin although nothing feeds them.
    fn loose_starts(&self, near: &[Near], is_enough: bool) -> Vec<Cell> {
        let is_loose =
            |spot: &usize| near[*spot].is_close(is_enough) && self.before[*spot].is_empty();
        let starts = (0..self.lines).filter(is_loose).filter_map(|spot| {
            let line = self.world.network.get(spot as LineId)?;
            let first = self.spec(line.lanes[0].part);
            (!first.kind.is_fixed()).then_some(first.cell)
        });
        starts.collect()
    }
}

/// How far a gate is: signs that would have to say something else, then belts.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Default)]
pub(super) struct Near {
    signs: u32,
    belts: u32,
}

impl Near {
    const NEVER: Near = Near { signs: FAR, belts: FAR };

    /// Whether there is a way at all, or one on which every sign is right.
    fn is_close(self, is_enough: bool) -> bool {
        if is_enough { self.signs == 0 } else { self != Near::NEVER }
    }
}

/// A rule nobody has filled in.
pub(super) fn is_blank(rule: &Rule) -> bool {
    match &rule.condition {
        Condition::None => true,
        Condition::Flight { flights } => flights.is_empty(),
        Condition::Gate { gates } => gates.is_empty(),
        _ => false,
    }
}

/// A rule about flights, not about what a bag is or how late it is.
pub(super) fn is_personal(rule: &Rule) -> bool {
    !rule.except
        && matches!(
            rule.condition,
            Condition::Flight { .. } | Condition::Gate { .. } | Condition::Airline { .. }
        )
}

/// Whether bags end somewhere else than at their gate, not only nowhere.
pub(super) fn strays(who: Who, lost: &[(State, Option<End>)]) -> bool {
    lost.iter().any(|(_, end)| match end {
        Some(End::Gate(stand)) => *stand != who.stand,
        Some(End::Found) => true,
        _ => false,
    })
}

/// Whether the way leads to the lost and found and to no gate at all: somebody put it where the way
/// went on.
fn ends_at_counter(lost: &[(State, Option<End>)]) -> bool {
    let ends = || lost.iter().filter_map(|(_, end)| end.as_ref());
    ends().any(|end| *end == End::Found) && !ends().any(|end| matches!(end, End::Gate(_)))
}

pub(super) fn distance(a: Cell, b: Cell) -> u32 {
    u32::from(a.x.abs_diff(b.x)) + u32::from(a.y.abs_diff(b.y))
}
