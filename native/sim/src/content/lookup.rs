//! Finding things of an airport by their name, and what follows from its list of flights.

use crate::bag::{Bag, Nature};
use crate::incident::IncidentDef;
use crate::share::checksum;
use crate::units::seconds;

use super::{Content, ContractDef};

impl Content {
    /// What a machine has to respect about this very bag: foil and boxes change that.
    pub fn nature(&self, bag: &Bag) -> Nature {
        match bag {
            _ if bag.is_box() => Nature::Bulky,
            _ if bag.wrapped => Nature::Plain,
            _ => self.bag(bag.kind).nature,
        }
    }

    /// Another number whenever the same orders may give another day: scores of one edition can be
    /// compared and proven.
    /// Whether a signed contract has its planes here today.
    pub fn flies(&self, contract: &str) -> bool {
        let alone = &self.airport.alone;
        alone.is_empty() || alone.iter().any(|id| id == contract)
    }

    pub fn edition(&self) -> u32 {
        checksum(&[self.revision.to_le_bytes(), crate::RULES.to_le_bytes()].concat())
    }

    pub fn day_ticks(&self) -> u32 {
        seconds(self.airport.day_seconds)
    }

    /// Length of a bag, averaged over everything that flies from here.
    pub fn ordinary_length(&self) -> u32 {
        let (mut length, mut bags) = (0, 0);
        for flight in &self.airport.flights {
            let shares: u32 = flight.mix.values().sum();
            for (kind, share) in &flight.mix {
                let count = flight.bags * share;
                length += u64::from(count) * self.bag(*kind).length as u64 / u64::from(shares);
                bags += u64::from(count) / u64::from(shares);
            }
        }
        (length / bags.max(1)) as u32
    }

    pub fn contract(&self, id: &str) -> Option<&ContractDef> {
        self.airport.contracts.iter().find(|contract| contract.id == id)
    }

    pub fn incident(&self, id: &str) -> Option<&IncidentDef> {
        self.airport.incidents.get(id).or_else(|| self.incidents.get(id))
    }

    pub fn flight_id(&self, code: &str) -> Option<u8> {
        self.airport.flights.iter().position(|flight| flight.code == code).map(|id| id as u8)
    }

    /// Whether a flight lands here full and its bags go to the people, not to a plane.
    pub fn comes_home(&self, flight: u8) -> bool {
        let stand = self.airport.flights[usize::from(flight)].stand;
        self.airport.stands[usize::from(stand)].reclaim
    }

    /// The stands a flight of `stand` may be sent to by the tower.
    pub fn pier_of(&self, stand: u8) -> Vec<u8> {
        let mine = self.airport.piers.iter().find(|pier| pier.contains(&stand));
        mine.cloned().unwrap_or_else(|| (0..self.airport.stands.len() as u8).collect())
    }
}
