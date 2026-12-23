//! Finds the first step from which a gate cannot be reached any more, and gives it a name.

use std::collections::VecDeque;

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
            Some(Fault { cause, cell, flights, halls, gate: Some(who.stand), partial })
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
        // A sign that sends some of the bags to another gate, while others find their own.
        let is_astray = strays(who, &lost);
        if let Some((part, last)) = sign
            && is_astray
            && self.spec(part).kind.has_rule()
        {
            let cause = self.sign_fault(part, who, walk.states[last].0);
            return fault(cause, self.spec(part).cell, partial);
        }
        let (cause, cell) = self.name(who, &lost, gate);
        fault(cause, cell, partial)
    }

    /// Puts a name to bags that are in `lost` and do not get to their gate.
    pub(super) fn name(
        &self,
        who: Who,
        lost: &[(State, Option<End>)],
        gate: Cell,
    ) -> (Cause, Cell) {
        let near = self.leading_to(gate);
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
        for state in states().filter(|_| !is_broken_off && !stops_short) {
            let Some(part) = self.turn_off(who, state, &near) else { continue };
            let cause = self.sign_fault(part, who, state);
            // One that turns the flight off means well when the belt behind it is broken.
            let means_well = cause == Cause::SentAway
                && self.spec(part).rule().is_some_and(is_personal)
                && ends_dead
                && !strays(who, lost);
            if means_well {
                continue;
            }
            // A sign before it does name the flight, but cannot read the bags.
            let unread = states().filter(|_| cause == Cause::NoExit).find_map(|state| {
                let signs = self.deciders(state.spot).into_iter();
                signs.filter(|part| self.sign_fault(*part, who, state) == Cause::NotRead).min()
            });
            return match unread {
                Some(part) => (Cause::NotRead, self.spec(part).cell),
                None => (cause, self.spec(part).cell),
            };
        }
        if let Some((state, _)) = lost.iter().find(|(_, end)| *end == Some(End::Gate(who.stand))) {
            return self.unscreened(state.screen, lost, gate);
        }
        // They ride past the gate for ever: the exit that leads there does not take them.
        let signs = states().flat_map(|state| {
            let ways = self.ways(state.spot).into_iter();
            let to_side = |next: usize, part: PartId| {
                let sign = self.spec(part);
                sign.kind.has_rule() && self.lane(part, sign.exit_side().0) == Some(next)
            };
            ways.filter_map(|(next, part)| part.map(|part| (part, next)))
                .filter(|(part, next)| to_side(*next, *part))
                .map(|(part, next)| (state, part, next))
                .collect::<Vec<_>>()
        });
        let shut = signs
            .filter(|_| !is_broken_off)
            .filter(|(state, part, next)| near[*next] < FAR && !self.answer(*part, who, *state).yes)
            .min_by_key(|(state, part, next)| {
                let cause = self.sign_fault(*part, who, *state);
                let is_about_bags = self.is_about_bags(*part);
                let cell = self.spec(*part).cell;
                (is_about_bags, cause != Cause::NotRead, near[*next], self.is_taken(*part), cell)
            });
        if let Some((state, part, _)) = shut {
            return (self.sign_fault(part, who, state), self.spec(part).cell);
        }
        let open_ring = lost.iter().find_map(|(_, end)| match end {
            Some(End::OpenRing(cell)) => Some(*cell),
            _ => None,
        });
        if let Some(cell) = open_ring {
            return (Cause::OpenRing, cell);
        }
        self.dead_end(who, lost, &near, gate)
            .map_or((Cause::GateCut, gate), |cell| (Cause::DeadEnd, cell))
    }

    /// The sign in front of a bag that takes it off the last belt to its gate.
    pub(super) fn turn_off(&self, who: Who, state: State, near: &[u32]) -> Option<PartId> {
        let Some(LineEnd::Node(part)) =
            self.world.network.get(state.spot as LineId).map(|line| line.end)
        else {
            return None;
        };
        let (ways, _) = self.step(who, state);
        let mut chosen = ways.iter().filter(|(_, part)| part.is_some()).peekable();
        chosen.peek()?;
        let is_off = chosen.all(|(next, _)| near[next.spot] == FAR);
        let had_choice = self.ways(state.spot).iter().any(|(next, _)| near[*next] < FAR);
        (is_off && had_choice && self.spec(part).kind.has_rule()).then_some(part)
    }

    /// Of several belts that end, the one that ends next to where the way to the gate begins.
    pub(super) fn dead_end(
        &self,
        who: Who,
        lost: &[(State, Option<End>)],
        near: &[u32],
        gate: Cell,
    ) -> Option<Cell> {
        let mut goals = self.loose_starts(near);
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

    /// Per place, how many belts lead from there to the gate, whatever the signs say.
    pub(super) fn leading_to(&self, gate: Cell) -> Vec<u32> {
        let mut near = vec![FAR; self.before.len()];
        let chute = self.world.layout.at(gate).map(LineEnd::Node);
        let lines = self.world.network.iter().filter(|(_, line)| Some(line.end) == chute);
        let mut open: VecDeque<usize> = lines.map(|(id, _)| id as usize).collect();
        open.iter().for_each(|spot| near[*spot] = 0);
        while let Some(spot) = open.pop_front() {
            for before in &self.before[spot] {
                if near[*before] == FAR {
                    near[*before] = near[spot] + 1;
                    open.push_back(*before);
                }
            }
        }
        near
    }

    /// Where belts to the gate begin although nothing feeds them.
    pub(super) fn loose_starts(&self, near: &[u32]) -> Vec<Cell> {
        let is_loose = |spot: &usize| near[*spot] < FAR && self.before[*spot].is_empty();
        let starts = (0..self.lines).filter(is_loose).filter_map(|spot| {
            let line = self.world.network.get(spot as LineId)?;
            let first = self.spec(line.lanes[0].part);
            (!first.kind.is_fixed()).then_some(first.cell)
        });
        starts.collect()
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

pub(super) fn distance(a: Cell, b: Cell) -> u32 {
    u32::from(a.x.abs_diff(b.x)) + u32::from(a.y.abs_diff(b.y))
}
