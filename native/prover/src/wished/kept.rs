//! Machines that once fulfilled a wish, kept as they stood. To play one again takes a second, to look for
//! it takes minutes; `tests/wishes` does the first on every push.

use serde::{Deserialize, Serialize};
use sim::content::Content;
use sim::part::PartSpec;

use super::{Case, Company, Found, Trial};

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Kept {
    /// What kind of machine it is.
    pub name: String,
    pub company: Company,
    pub seed: u64,
    /// Gate of every flight.
    pub gates: Vec<(String, u8)>,
    pub place: Vec<PartSpec>,
}

impl Kept {
    pub fn of(found: &Found, content: &Content, company: Company, seed: u64) -> Self {
        let code = |flight: u8| content.airport.flights[usize::from(flight)].code.clone();
        Self {
            name: found.name.to_owned(),
            company,
            seed,
            gates: found.gates.iter().map(|(flight, stand)| (code(*flight), *stand)).collect(),
            place: found.place.clone(),
        }
    }

    /// The same day once more.
    pub fn play(&self, case: &Case, content: Content) -> Result<Trial, String> {
        let gates =
            self.gates.iter().filter_map(|(code, stand)| Some((content.flight_id(code)?, *stand)));
        let gates: Vec<(u8, u8)> = gates.collect();
        let evening = case.evening(content, self.company, self.seed)?;
        let trial = evening.play_at(&gates, self.place.clone());
        trial.ok_or_else(|| format!("nobody can build {}", self.name))
    }
}
