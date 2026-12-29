//! Mistakes in the game data that no form can show: a contract for a flight nobody knows, two planes on
//! one stand.

use std::collections::BTreeSet;

use crate::bag::BagKind;
use crate::content::{Content, FlightDef, MOST_FLIGHTS};
use crate::fuse::Spell;
use crate::grid::Cell;
use crate::keepsake::Keepsake;
use crate::part::PartKind;
use crate::units::{HALF, LONGEST_BAG};
use crate::upstairs;
use crate::wish;

impl Content {
    /// Problems in the data, empty when it is fine.
    pub fn check(&self) -> Vec<String> {
        let mut problems = Vec::new();
        for kind in PartKind::ALL {
            if !self.parts.contains_key(&kind) {
                problems.push(format!("part {kind:?} has no entry"));
            }
        }
        for kind in BagKind::ALL {
            match self.bags.get(&kind) {
                None => problems.push(format!("bag {kind:?} has no entry")),
                Some(bag) if bag.length < HALF / 2 || bag.length > LONGEST_BAG => {
                    problems.push(format!("bag {kind:?} has a length no belt can carry"));
                }
                Some(_) => {}
            }
        }
        self.check_airport(&mut problems);
        self.check_flights(&mut problems);
        self.check_contracts(&mut problems);
        self.check_works(&mut problems);
        self.check_incidents(&mut problems);
        self.check_scenarios(&mut problems);
        problems
    }

    fn check_airport(&self, problems: &mut Vec<String>) {
        let airport = &self.airport;
        let (width, height) = airport.size;
        if !(1..=2).contains(&airport.floors) {
            problems.push("an airport has one floor or two".into());
        }
        let inside = |cell: Cell| {
            let (below, exists) = (cell.downstairs(), !cell.is_upstairs() || airport.floors > 1);
            exists && below.x >= 0 && below.y >= 0 && below.x < width && below.y < height
        };
        for opening in airport.sources.iter().chain(&airport.stands) {
            if !inside(opening.cell) {
                problems.push(format!("opening at {:?} is outside", opening.cell));
            }
        }
        if airport.first_power > airport.power {
            problems.push("the first evening has more power than there is".into());
        }
        let is_spell = |spell: &Spell| spell.from < spell.to && (1..=200).contains(&spell.percent);
        let is_dead = airport.power.is_none() && !airport.spells.is_empty();
        if is_dead || !airport.spells.iter().all(is_spell) {
            problems.push("other power at hours that do not exist".into());
        }
        if airport.goal as usize > airport.contracts.len() || airport.goal == 0 {
            problems.push("the goal needs more contracts than there are".into());
        }
        if airport.clock.0 >= airport.clock.1 || airport.day_seconds == 0 {
            problems.push("the day has no length".into());
        }
        if airport.troubles.as_ref().is_some_and(|plan| plan.every == 0 || plan.kinds.is_empty()) {
            problems.push("trouble without a kind or a rhythm".into());
        }
        let is_mixed = |pier: &Vec<u8>| {
            let waits = |stand: &u8| airport.stands.get(usize::from(*stand)).map(|at| at.reclaim);
            pier.iter().any(|stand| waits(stand) != waits(&pier[0]))
        };
        if airport.stands.iter().any(|stand| stand.reclaim)
            && (airport.piers.is_empty() || airport.piers.iter().any(is_mixed))
        {
            problems.push("families do not wait among the gates".into());
        }
        let mut stands: Vec<u8> = airport.piers.concat();
        stands.sort_unstable();
        if !stands.is_empty() && !stands.into_iter().eq(0..airport.stands.len() as u8) {
            problems.push("every stand belongs to one pier".into());
        }
        let is_court = |cell| airport.court.is_some_and(|court| court.contains(cell));
        if airport.parcels.iter().flat_map(|parcel| parcel.area.cells()).any(is_court) {
            problems.push("a piece of land reaches into the yard".into());
        }
        if !airport.parcels.iter().any(|parcel| parcel.cost == 0) {
            problems.push("no ground to start on".into());
        }
    }

    fn check_incidents(&self, problems: &mut Vec<String>) {
        for (id, incident) in self.incidents.iter().chain(&self.airport.incidents) {
            let told = |what| format!("incident {id} {what}");
            problems.extend(incident.problems(self.airport.day_seconds).into_iter().map(told));
        }
        let kinds = || self.airport.troubles.iter().flat_map(|plan| &plan.kinds);
        for (id, incident) in &self.airport.incidents {
            let after =
                incident.when.iter().flat_map(|when| when.after.iter().chain(&when.pleased));
            // A schedule of one day deals other contracts, and tells no stories.
            let tells = self.play.rules.stories;
            let unknown = after.filter(|contract| tells && self.contract(contract).is_none());
            let told =
                |contract| format!("incident {id} waits for {contract}, which does not exist");
            problems.extend(unknown.map(told));
            if incident.when.is_none() && !kinds().any(|kind| kind == id) {
                problems.push(format!("incident {id} never happens"));
            }
        }
        for one in self.airport.shift.iter().flat_map(|shift| &shift.people) {
            let asks = self.incident(&one.id).and_then(|def| def.asks.as_ref());
            if !asks.is_some_and(|asks| asks.all_day && asks.about.is_some()) {
                problems.push(format!("nobody knows what {} does on shift", one.id));
            }
        }
        let has_turn = |id: &&String| self.incident(id).is_some_and(|def| def.when.is_none());
        let unknown = kinds().filter(|id| !has_turn(id));
        problems.extend(unknown.map(|id| format!("incident {id} cannot take turns")));
    }

    fn check_flights(&self, problems: &mut Vec<String>) {
        let airport = &self.airport;
        if airport.flights.len() > MOST_FLIGHTS {
            problems.push(format!("more than {MOST_FLIGHTS} flights"));
        }
        let mut codes = BTreeSet::new();
        for flight in &airport.flights {
            let code = &flight.code;
            if code.chars().count() != 2 || !codes.insert(code) {
                problems.push(format!("flight code {code} is not two letters or used twice"));
            }
            if !self.airlines.contains_key(&flight.airline) {
                problems.push(format!("flight {code}: unknown airline"));
            }
            if flight.source as usize >= airport.sources.len()
                || flight.stand as usize >= airport.stands.len()
            {
                problems.push(format!("flight {code}: no such hall or stand"));
            }
            let ordered = flight.checkin.0 < flight.checkin.1
                && flight.checkin.1 < flight.close
                && flight.open < flight.close
                && flight.close < airport.day_seconds;
            if !ordered {
                problems.push(format!("flight {code}: times out of order"));
            }
            for transfer in &flight.transfers {
                let hatch = airport.sources.get(transfer.source as usize);
                if hatch.is_none_or(|opening| !opening.hatch) || transfer.at + 8 >= flight.close {
                    problems.push(format!("flight {code}: transfer that cannot arrive"));
                }
            }
            let lands = airport.sources.get(flight.source as usize).map(|place| place.hatch);
            let is_awaited = airport.stands.get(flight.stand as usize).map(|place| place.reclaim);
            if lands != is_awaited {
                problems.push(format!("flight {code}: from a hatch to a family, or neither"));
            }
            if lands == Some(true) && (flight.announce.is_some() || !flight.transfers.is_empty()) {
                problems.push(format!("flight {code}: who comes home has nowhere else to go"));
            }
            if flight.bags == 0 || flight.mix.values().sum::<u32>() == 0 {
                problems.push(format!("flight {code}: nothing to load"));
            }
        }
        problems.extend(clashes(&airport.flights.iter().collect::<Vec<_>>()));
    }

    /// Problems of an evening with these contracts: planes that stand in each other's way, and wishes
    /// that nobody could fulfil.
    pub fn check_evening(&self, contracts: &[String]) -> Vec<String> {
        let contracts: Vec<_> = contracts.iter().filter_map(|id| self.contract(id)).collect();
        let codes = contracts.iter().flat_map(|contract| &contract.flights);
        let flights = codes.filter_map(|code| self.flight_id(code));
        let flights = flights.map(|id| &self.airport.flights[usize::from(id)]);
        let wishes =
            contracts.iter().filter_map(|contract| Some((contract, contract.wish.as_ref()?)));
        let mut problems = clashes(&flights.collect::<Vec<_>>());
        problems.extend(wishes.flat_map(|(contract, wish)| wish.problems(contract, self)));
        problems.extend(wish::check_windows(self));
        problems
    }

    fn check_contracts(&self, problems: &mut Vec<String>) {
        let mut taken = BTreeSet::new();
        let is_here = |one: &Keepsake| self.play.rules.stories && one.airport == self.airport.id;
        for (id, keepsake) in self.keepsakes.iter().filter(|(_, one)| is_here(one)) {
            problems.extend(keepsake.deed.problem(self).map(|why| format!("keepsake {id}: {why}")));
        }
        for contract in &self.airport.contracts {
            for code in &contract.flights {
                if self.flight_id(code).is_none() || !taken.insert(code) {
                    problems.push(format!("contract {}: flight {code} is wrong", contract.id));
                }
            }
            if contract.target > 100 || contract.flights.is_empty() {
                problems.push(format!("contract {} cannot be judged", contract.id));
            }
            if let Some(wish) = &contract.wish {
                problems.extend(wish.problems(contract, self));
            }
            if contract.thanks.iter().any(|thanks| thanks.at_once().is_none()) {
                problems.push(format!("contract {}: no day is left for its thanks", contract.id));
            }
        }
        problems.extend(wish::check_windows(self));
        problems.extend(upstairs::problems(self));
        for id in &self.airport.signed {
            if self.contract(id).is_none() {
                problems.push(format!("signed contract {id} does not exist"));
            }
        }
    }
}

/// Planes that would be at one stand at the same time.
fn clashes(flights: &[&FlightDef]) -> Vec<String> {
    let mut problems = Vec::new();
    for (index, a) in flights.iter().enumerate() {
        for b in &flights[index + 1..] {
            let apart = a.close <= b.open || b.close <= a.open;
            // Planes with the signs of others come on the one evening without those.
            let meet = a.like.is_some() == b.like.is_some();
            if a.stand == b.stand && !apart && meet {
                problems.push(format!("{} and {} share stand {}", a.code, b.code, a.stand));
            }
        }
    }
    problems
}
