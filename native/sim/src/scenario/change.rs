//! What a scenario does to an airport before anybody plays it.

use serde::{Deserialize, Serialize};

use crate::content::{Content, ContractDef};
use crate::grid::Area;
use crate::part::PartKind;
use crate::rng::Rng;

/// Money in a purse comes in steps of this.
const NOTE: u32 = 500;

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(tag = "do", rename_all = "snake_case", deny_unknown_fields)]
pub enum Change {
    /// Between `least` and `most` contracts that need no building work, all of them signed. The day is
    /// won with all of them.
    DrawContracts {
        least: usize,
        most: usize,
    },
    /// Only these contracts, all of them signed.
    Sign {
        contracts: Vec<String>,
    },
    /// Money to start with: this much, and more for each bag of the contracts there are.
    Purse {
        base: u32,
        #[serde(default)]
        per_bag: u32,
    },
    /// Airlines pay and fine this much of what they usually do.
    Pay {
        percent: u32,
    },
    /// What a part costs, of what it usually does. All parts when none is named.
    Price {
        #[serde(default)]
        parts: Vec<PartKind>,
        percent: u32,
    },
    /// So many parts of a kind and no more.
    Most {
        part: PartKind,
        count: u32,
    },
    FreeLand,
    /// Nothing has to be unlocked.
    AllParts,
    /// Nobody has left a machine behind.
    EmptyHall,
    /// Nobody builds here.
    Close {
        areas: Vec<Area>,
    },
    /// With this chance something goes wrong every day, and else never.
    Troubles {
        percent: u32,
    },
}

impl Change {
    pub(super) fn is_possible(&self) -> bool {
        match self {
            Change::DrawContracts { least, most } => (1..=*most).contains(least),
            Change::Sign { contracts } => !contracts.is_empty(),
            _ => true,
        }
    }

    pub(super) fn make(&self, content: &mut Content, rng: &mut Rng) {
        let airport = &mut content.airport;
        match self {
            Change::DrawContracts { least, most } => {
                airport.contracts.retain(|contract| contract.needs.is_none());
                rng.shuffle(&mut airport.contracts);
                let more = rng.below((most - least + 1) as u32) as usize;
                airport.contracts.truncate(least + more);
                airport.contracts.sort_by_key(|contract| (contract.day, contract.id.clone()));
                sign_all(content);
            }
            Change::Sign { contracts } => {
                airport.contracts.retain(|contract| contracts.contains(&contract.id));
                sign_all(content);
            }
            Change::Purse { base, per_bag } => {
                let flies = |code: &String| {
                    airport.contracts.iter().any(|contract| contract.flights.contains(code))
                };
                let flights = airport.flights.iter().filter(|def| flies(&def.code));
                let bags: u32 = flights.map(|def| def.all_bags()).sum();
                airport.money = (base + per_bag * bags).next_multiple_of(NOTE);
            }
            Change::Pay { percent } => {
                let paid = |sum: &mut u32| *sum = *sum * percent / 100;
                airport.contracts.iter_mut().for_each(|contract| paid(&mut contract.reward));
                paid(&mut airport.fee);
            }
            Change::Price { parts, percent } => {
                for (kind, info) in &mut content.parts {
                    if parts.is_empty() || parts.contains(kind) {
                        info.cost = info.cost * percent / 100;
                    }
                }
            }
            Change::Most { part, count } => {
                airport.most.insert(*part, *count);
            }
            Change::FreeLand => airport.parcels.iter_mut().for_each(|parcel| parcel.cost = 0),
            Change::AllParts => {
                airport.parts.extend(airport.unlocks.drain(..).flat_map(|unlock| unlock.parts));
                airport.arrives.values_mut().for_each(|day| *day = 1);
                airport.parts.sort_unstable();
                airport.parts.dedup();
            }
            Change::EmptyHall => airport.built.clear(),
            Change::Close { areas } => airport.solid.extend(areas),
            Change::Troubles { percent } => {
                airport.troubles = airport.troubles.take().filter(|_| rng.percent(*percent));
                if let Some(troubles) = &mut airport.troubles {
                    (troubles.from_day, troubles.every) = (1, 1);
                    rng.shuffle(&mut troubles.kinds);
                }
            }
        }
    }
}

fn sign_all(content: &mut Content) {
    let airport = &mut content.airport;
    let id = |contract: &ContractDef| contract.id.clone();
    airport.signed = airport.contracts.iter().map(id).collect();
    airport.goal = airport.contracts.len() as u32;
}
