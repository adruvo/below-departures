//! The ways bags can take between belts and loops, and what every rule on them answers.

use std::collections::HashMap;

use super::naming::is_personal;
use super::state::{Answer, End, Phase, Screen, State, Who};
use crate::bag::{BagKind, Nature};
use crate::grid::Cell;
use crate::hold::Until;
use crate::line::{LineEnd, LineId, NO_LINE};
use crate::part::{Config, IN_BACK, OUT_FRONT, OUT_LEFT, OUT_RIGHT, PartId, PartKind, PartSpec};
use crate::rule::{Condition, Rule, Status, TravelClass};
use crate::world::World;

/// The ways between lines and loops, whatever the rules say.
pub(super) struct Map<'a> {
    pub(super) world: &'a World,
    pub(super) lines: usize,
    /// Per place, the ones that lead to it.
    pub(super) before: Vec<Vec<usize>>,
    pub(super) ring_of: HashMap<PartId, usize>,
    /// Places where nothing moves today, and why there.
    still: HashMap<usize, Cell>,
}

impl<'a> Map<'a> {
    pub(super) fn new(world: &'a World) -> Self {
        let lines = world.network.capacity();
        let rings = &world.network.rings;
        let mut ring_of = HashMap::new();
        for (index, ring) in rings.iter().enumerate() {
            ring_of.extend(ring.tiles.iter().map(|tile| (tile.part, lines + index)));
        }
        let mut still: HashMap<usize, Cell> =
            world.still_lines().into_iter().map(|(line, cell)| (line as usize, cell)).collect();
        for (index, ring) in rings.iter().enumerate() {
            let cell = ring.tiles.iter().find(|tile| world.layout.is_still(tile.cell));
            still.extend(cell.map(|tile| (lines + index, tile.cell)));
        }
        let mut map =
            Self { world, lines, before: vec![Vec::new(); lines + rings.len()], ring_of, still };
        for spot in 0..lines + rings.len() {
            for (next, _) in map.ways(spot) {
                map.before[next].push(spot);
            }
        }
        map
    }

    pub(super) fn spec(&self, part: PartId) -> &'a PartSpec {
        &self.world.layout.part(part).spec
    }

    pub(super) fn lane(&self, part: PartId, slot: usize) -> Option<usize> {
        let line = self.world.layout.part(part).lines[slot];
        (line != NO_LINE).then_some(line as usize)
    }

    /// Where bags can go from a place at all, with the part that decides.
    pub(super) fn ways(&self, spot: usize) -> Vec<(usize, Option<PartId>)> {
        if spot >= self.lines {
            let ring = &self.world.network.rings[spot - self.lines];
            let exits = ring.tiles.iter().filter(|tile| self.spec(tile.part).kind.has_rule());
            let lane = |part: PartId| self.lane(part, self.spec(part).exit_side().0);
            return exits
                .filter_map(|tile| lane(tile.part).map(|line| (line, Some(tile.part))))
                .collect();
        }
        let Some(line) = self.world.network.get(spot as LineId) else { return Vec::new() };
        match line.end {
            LineEnd::Dead => Vec::new(),
            LineEnd::Line(next) => vec![(next as usize, None)],
            LineEnd::Node(part) => match self.spec(part).kind {
                PartKind::CartStart => {
                    self.behind_cart(part).map(|line| (line, None)).into_iter().collect()
                }
                PartKind::Crossing => {
                    self.across(part, spot).map(|line| (line, None)).into_iter().collect()
                }
                kind if kind.is_track() => {
                    self.ring_of.get(&part).map(|ring| (*ring, None)).into_iter().collect()
                }
                kind => {
                    let decides =
                        kind.has_rule() || matches!(kind, PartKind::Scanner | PartKind::BigScanner);
                    // A splitter does not use a side where nothing is.
                    let is_used = |slot: &usize| {
                        kind != PartKind::Splitter
                            || self.spec(part).exits().iter().any(|port| {
                                port.slot == *slot && self.world.layout.taker(*port).is_some()
                            })
                    };
                    let lanes = [OUT_FRONT, OUT_LEFT, OUT_RIGHT].into_iter();
                    lanes
                        .filter(is_used)
                        .filter_map(|slot| self.lane(part, slot))
                        .map(|line| (line, decides.then_some(part)))
                        .collect()
                }
            },
        }
    }

    pub(super) fn behind_cart(&self, start: PartId) -> Option<usize> {
        let end = self.world.layout.at(self.spec(start).partner()?)?;
        self.lane(end, OUT_FRONT)
    }

    pub(super) fn across(&self, part: PartId, from: usize) -> Option<usize> {
        let straight = self.lane(part, IN_BACK) == Some(from);
        self.lane(part, if straight { OUT_FRONT } else { self.spec(part).exit_side().0 })
    }

    /// The next places of a bag, and how it ends up when there is none.
    pub(super) fn step(
        &self,
        who: Who,
        state: State,
    ) -> (Vec<(State, Option<PartId>)>, Option<End>) {
        let mut next: Vec<(State, Option<PartId>)> = Vec::new();
        if state.phase < Phase::Open {
            let later = if state.phase == Phase::Unknown { Phase::Early } else { Phase::Open };
            next.push((State { phase: later, ..state }, None));
        }
        if let Some(cell) = self.still.get(&state.spot) {
            return (next, Some(End::Still(*cell)));
        }
        if state.spot >= self.lines {
            for (line, part) in self.ways(state.spot) {
                let Some(part) = part else { continue };
                if self.answer(part, who, state).yes {
                    next.push((State { spot: line, ..state }, Some(part)));
                }
            }
            return (next, Some(End::Rides));
        }
        let line = self.world.network.line(state.spot as LineId);
        let part = match line.end {
            LineEnd::Dead => return (next, Some(End::Dead(line.lanes[line.lanes.len() - 1].cell))),
            LineEnd::Line(_) => None,
            LineEnd::Node(part) => Some(part),
        };
        let Some(part) = part else {
            next.extend(
                self.ways(state.spot).into_iter().map(|(spot, _)| (State { spot, ..state }, None)),
            );
            return (next, None);
        };
        let spec = self.spec(part);
        let front = self.lane(part, OUT_FRONT);
        let side = self.lane(part, spec.exit_side().0);
        let mut ways: Vec<State> = Vec::new();
        match spec.kind {
            PartKind::Chute => {
                let Config::Fixed(stand) = spec.config else { return (next, None) };
                return (next, Some(End::Gate(stand)));
            }
            PartKind::LostFound => return (next, Some(End::Found)),
            kind if kind.is_track() && !self.ring_of.contains_key(&part) => {
                return (next, Some(End::OpenRing(self.open_end(spec.cell))));
            }
            PartKind::Reader => {
                ways.extend(front.map(|spot| State { spot, read: true, ..state }));
            }
            PartKind::SecondLook => {
                ways.extend(front.map(|spot| State { spot, screen: Screen::Cleared, ..state }));
            }
            // It keeps every bag whose flight it can read until the gate is known and open.
            kind if kind.is_store() && state.read => {
                ways.extend(front.map(|spot| State { spot, phase: Phase::Open, ..state }));
            }
            PartKind::HoldBar if spec.until() == Some(Until::Gate(who.stand)) => {
                ways.extend(front.map(|spot| State { spot, phase: Phase::Open, ..state }));
            }
            PartKind::Diverter => {
                let answer = self.answer(part, who, state);
                if answer.yes {
                    ways.extend(side.or(front).map(|spot| State { spot, ..state }));
                }
                if answer.no {
                    ways.extend(front.map(|spot| State { spot, ..state }));
                }
            }
            PartKind::Scanner | PartKind::BigScanner => {
                let alarm = if state.screen == Screen::Cleared { Some(false) } else { who.flagged };
                let alarm = Answer::of(alarm);
                if alarm.no {
                    ways.extend(front.map(|spot| State { spot, screen: Screen::Cleared, ..state }));
                }
                if alarm.yes {
                    let screen = Screen::Suspicious;
                    ways.extend(side.or(front).map(|spot| State { spot, screen, ..state }));
                }
            }
            _ => ways
                .extend(self.ways(state.spot).into_iter().map(|(spot, _)| State { spot, ..state })),
        }
        let is_over = ways.is_empty();
        next.extend(ways.into_iter().map(|way| (way, Some(part))));
        (next, is_over.then_some(End::Dead(spec.cell)))
    }

    /// The last tile of a piece of track that does not close.
    pub(super) fn open_end(&self, from: Cell) -> Cell {
        let layout = &self.world.layout;
        let mut at = from;
        for _ in 0..layout.cell_count() {
            let Some(part) = layout.part_at(at) else { break };
            let ahead = at.step(part.spec.dir);
            let goes_on = layout.part_at(ahead).is_some_and(|next| {
                next.spec.kind.is_track() && next.spec.dir != part.spec.dir.back()
            });
            if !goes_on {
                break;
            }
            at = ahead;
        }
        at
    }

    pub(super) fn answer(&self, part: PartId, who: Who, state: State) -> Answer {
        let Some(rule) = self.spec(part).rule() else { return Answer::sure(false) };
        self.ask(rule, who, state)
    }

    /// What [`Rule::matches`] says, for bags of which not everything is known.
    pub(super) fn ask(&self, rule: &Rule, who: Who, state: State) -> Answer {
        if rule.full {
            // Nobody knows how full it will be: some of them leave here, and never all.
            let mine = Rule { full: false, ..rule.clone() };
            let is_any = mine.condition == Condition::None;
            return Answer { yes: is_any || self.ask(&mine, who, state).yes, no: true };
        }
        let needs_reading = !matches!(
            rule.condition,
            Condition::Kind { .. } | Condition::Status { .. } | Condition::Marked
        );
        if rule.condition == Condition::None || (needs_reading && !state.read) {
            return Answer::sure(false);
        }
        let hit = match &rule.condition {
            Condition::None => Answer::sure(false),
            Condition::Kind { kind } => self.is_kind(who, *kind),
            Condition::Marked => self.is_marked(who),
            Condition::Status { status } => Answer::sure(match status {
                Status::Unread => !state.read,
                Status::Unscreened => state.screen == Screen::None,
                Status::Cleared => state.screen == Screen::Cleared,
                Status::Suspicious => state.screen == Screen::Suspicious,
                Status::Early => state.read && state.phase < Phase::Open,
                Status::Late => false,
            }),
            Condition::Flight { flights } => Answer::sure(flights.contains(&who.flight)),
            Condition::Gate { gates } => {
                Answer::sure(state.phase > Phase::Unknown && gates.contains(&who.stand))
            }
            Condition::Airline { airline } => {
                Answer::sure(self.world.flights.airline(who.flight) == Some(airline))
            }
            Condition::Class { class } => {
                let is_mine = |priority: bool| priority == (*class == TravelClass::Priority);
                Answer::of(who.priority.map(is_mine))
            }
            Condition::TimeLeft { .. } => Answer::of(None),
        };
        if rule.except { Answer { yes: hit.no, no: hit.yes } } else { hit }
    }

    pub(super) fn is_kind(&self, who: Who, kind: BagKind) -> Answer {
        if who.kind.is_some() {
            return Answer::of(who.kind.map(|mine| mine == kind));
        }
        let arrivals = &self.world.flights.get(who.flight).arrivals;
        Answer {
            yes: arrivals.iter().any(|bag| bag.kind == kind),
            no: arrivals.iter().any(|bag| bag.kind != kind),
        }
    }

    /// One of the bags of the flight at most.
    fn is_marked(&self, who: Who) -> Answer {
        let arrivals = &self.world.flights.get(who.flight).arrivals;
        Answer { yes: arrivals.iter().any(|bag| bag.marked), no: true }
    }

    pub(super) fn is_home(&self, who: Who, state: State, end: Option<End>) -> bool {
        end == Some(End::Gate(who.stand)) && self.may_board(who, state.screen)
    }

    pub(super) fn may_board(&self, who: Who, screen: Screen) -> bool {
        let content = &self.world.content;
        let is_sealed = who.kind.is_some_and(|kind| content.bag(kind).nature == Nature::Sealed);
        !content.airport.security || is_sealed || screen == Screen::Cleared
    }

    /// How bags leave their opening.
    pub(super) fn start(&self, who: Who) -> State {
        let is_hatch = self.world.content.airport.sources[usize::from(who.source)].hatch;
        let flight = self.world.flights.get(who.flight);
        // Bags that come after the call know their gate from the start.
        let mut arrivals = flight.arrivals.iter().filter(|bag| bag.source == who.source);
        let is_uncalled = arrivals.any(|bag| bag.tick < flight.announced);
        State {
            spot: self.world.source_line(usize::from(who.source)) as usize,
            read: false,
            screen: if is_hatch { Screen::Cleared } else { Screen::None },
            phase: if is_uncalled { Phase::Unknown } else { Phase::Early },
        }
    }

    /// Whether a sign names the bags, but nothing takes them at its side.
    pub(super) fn is_open_sign(&self, part: PartId, who: Who, state: State) -> bool {
        let spec = self.spec(part);
        spec.kind.has_rule()
            && self.lane(part, spec.exit_side().0).is_none()
            && spec.rule().is_some_and(is_personal)
            && self.answer(part, who, state).yes
    }
}
