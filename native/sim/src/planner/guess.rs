//! What the game already knows about a new diverter: where its side leads, and so whose bags belong
//! there. The player may say otherwise at any time.

use std::collections::BTreeSet;

use crate::command::Command;
use crate::grid::Cell;
use crate::part::{Config, PartId, PartKind, PartSpec, Port};
use crate::rule::{Condition, Rule};
use crate::world::World;

impl World {
    /// The parts of an edit, with a rule on every diverter and exit that has none yet and whose side
    /// leads to gates. Old ones join the edit when they get theirs. `by_gate` names the gates
    /// instead of the flights that leave from there tomorrow.
    pub fn with_rules(
        &self,
        remove: &[Cell],
        mut place: Vec<PartSpec>,
        by_gate: bool,
    ) -> Vec<PartSpec> {
        let mut trial = self.clone();
        let edit = Command::Edit { remove: remove.to_vec(), place: place.clone() };
        if trial.apply(edit).is_err() {
            return place;
        }
        let is_blank = |spec: &PartSpec| {
            let is_open = |rule: &Rule| rule.condition == Condition::None && !rule.full;
            spec.kind.has_rule() && spec.rule().is_none_or(is_open)
        };
        let signs = trial.layout.iter().map(|(_, part)| &part.spec);
        for sign in signs.filter(|spec| is_blank(spec)) {
            let Some(rule) = trial.guess(sign, by_gate) else { continue };
            let told = PartSpec { config: Config::Rule(rule), ..sign.clone() };
            match place.iter_mut().find(|new| new.cell == sign.cell) {
                Some(new) => *new = told,
                None => place.push(told),
            }
        }
        place
    }

    fn guess(&self, sign: &PartSpec, by_gate: bool) -> Option<Rule> {
        let (side, _) = sign.exit_side();
        let (mut mine, mut others) = (BTreeSet::new(), BTreeSet::new());
        for port in sign.exits() {
            match self.gates_behind(port) {
                Some(gates) if port.slot == side => mine.extend(gates),
                Some(gates) => others.extend(gates),
                None if port.slot == side => return None,
                None => {}
            }
        }
        let gates: Vec<u8> = mine.difference(&others).copied().collect();
        if gates.is_empty() || by_gate {
            return (!gates.is_empty()).then(|| Rule::gates(gates));
        }
        let flights = self.flights.active().filter(|(_, flight)| gates.contains(&flight.stand));
        let flights: Vec<u8> = flights.map(|(id, _)| id).collect();
        (!flights.is_empty()).then(|| Rule::flights(flights))
    }

    /// The gates that the belts behind an exit lead to. `None` when they lead onto a loop: from there
    /// a bag gets everywhere.
    fn gates_behind(&self, port: Port) -> Option<BTreeSet<u8>> {
        let mut gates = BTreeSet::new();
        let mut seen: BTreeSet<PartId> = BTreeSet::new();
        let mut open: Vec<PartId> = self.layout.taker(port).map(|(id, _)| id).into_iter().collect();
        while let Some(id) = open.pop() {
            if !seen.insert(id) {
                continue;
            }
            let spec = &self.layout.part(id).spec;
            if spec.kind.is_track() {
                return None;
            }
            if spec.kind == PartKind::Chute {
                let mut stands = self.content.airport.stands.iter();
                let stand = stands.position(|stand| stand.cell == spec.cell);
                gates.extend(stand.map(|id| id as u8));
            }
            if spec.kind == PartKind::CartStart {
                open.extend(spec.partner().and_then(|cell| self.layout.at(cell)));
            }
            let ports = spec.exits().into_iter();
            open.extend(ports.filter_map(|port| self.layout.taker(port)).map(|(id, _)| id));
        }
        Some(gates)
    }
}
