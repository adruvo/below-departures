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
    /// Those from the evenings before, where it was not everybody of the case.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub before: Option<Vec<String>>,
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
            before: None,
        }
    }

    /// The same machine on a day with others in the hall.
    pub fn beside(&self, before: &[String]) -> Self {
        Self { company: Company::All, before: Some(before.to_owned()), ..self.clone() }
    }

    /// The same day once more.
    pub fn play(&self, case: &Case, content: Content) -> Result<Trial, String> {
        let before = self.before.as_ref().unwrap_or(&case.before).clone();
        let case = Case { before, ..case.clone() };
        let gates =
            self.gates.iter().filter_map(|(code, stand)| Some((content.flight_id(code)?, *stand)));
        let gates: Vec<(u8, u8)> = gates.collect();
        let evening = case.evening(content, self.company, self.seed)?;
        let trial = evening.play_at(&gates, self.place.clone());
        trial.ok_or_else(|| format!("nobody can build {}", self.name))
    }
}
