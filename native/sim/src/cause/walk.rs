//! All places the bags of one flight get to, and from which of them their gate is in reach.

use std::collections::{HashMap, VecDeque};

use super::map::Map;
use super::state::{End, State, Who};
use crate::part::PartId;

/// All states bags get to, and which of them are safe.
pub(super) struct Walk {
    pub(super) states: Vec<(State, Option<End>)>,
    /// With the part that decides where there is one.
    pub(super) next: Vec<Vec<(usize, Option<PartId>)>>,
    pub(super) safe: Vec<bool>,
}

/// Where bags take a way that does not lead to their gate.
pub(super) struct Mistake {
    pub(super) from: usize,
    /// What parted them from the others, and the last state before it.
    pub(super) sign: Option<(PartId, usize)>,
    /// Other bags are on the right way.
    pub(super) partial: bool,
}

impl Walk {
    pub(super) fn new(map: &Map, who: Who, start: State) -> Self {
        let mut numbers: HashMap<usize, usize> = HashMap::from([(start.index(), 0)]);
        let mut states = vec![(start, None)];
        let mut next: Vec<Vec<(usize, Option<PartId>)>> = Vec::new();
        let mut before: Vec<Vec<usize>> = vec![Vec::new()];
        while next.len() < states.len() {
            let at = next.len();
            let (ways, end) = map.step(who, states[at].0);
            states[at].1 = end;
            let mut mine = Vec::with_capacity(ways.len());
            for (state, part) in ways {
                let number = *numbers.entry(state.index()).or_insert_with(|| {
                    states.push((state, None));
                    before.push(Vec::new());
                    states.len() - 1
                });
                before[number].push(at);
                mine.push((number, part));
            }
            next.push(mine);
        }
        let mut safe = vec![false; states.len()];
        let homes = states.iter().enumerate();
        let mut open: Vec<usize> = homes
            .filter(|(_, (state, end))| map.is_home(who, *state, *end))
            .map(|(number, _)| number)
            .collect();
        while let Some(number) = open.pop() {
            if !std::mem::replace(&mut safe[number], true) {
                open.extend(&before[number]);
            }
        }
        Self { states, next, safe }
    }

    /// The first state that is not safe, and whether other bags are.
    pub(super) fn mistake(&self) -> Option<Mistake> {
        if !self.safe[0] {
            return Some(Mistake { from: 0, sign: None, partial: false });
        }
        let edges = self.next.iter().enumerate().filter(|(number, _)| self.safe[*number]);
        let mut lost = edges.flat_map(|(last, next)| {
            let lost = next.iter().filter(|(next, _)| !self.safe[*next]);
            lost.map(move |(from, sign)| (*from, sign.map(|part| (part, last))))
        });
        lost.next().map(|(from, sign)| Mistake { from, sign, partial: true })
    }

    /// Everything a bag can still get to from a state.
    pub(super) fn behind(&self, from: usize) -> Vec<(State, Option<End>)> {
        let mut seen = vec![false; self.states.len()];
        let mut found = Vec::new();
        let mut open = VecDeque::from([from]);
        seen[from] = true;
        while let Some(number) = open.pop_front() {
            found.push(self.states[number]);
            for (next, _) in &self.next[number] {
                if !std::mem::replace(&mut seen[*next], true) {
                    open.push_back(*next);
                }
            }
        }
        found
    }
}
