//! Stories go on from one airport to the next. In `content/stories.json` each has its steps by name, and a
//! step is an incident with the airport where it happens: a page in the evening, a call, something on
//! the board. For the rules of an airport they are incidents of its own, `quiet_passenger` and
//! `postcard` become `quiet_passenger_postcard`.

use std::collections::BTreeMap;

use serde_json::Value;

use crate::content::Names;
use crate::incident::IncidentDef;

/// Steps by story and name.
pub(super) type Stories = BTreeMap<String, BTreeMap<String, Value>>;

/// The steps of all stories at one airport.
pub(super) fn steps_at(
    airport: &str,
    stories: Stories,
    names: &Names,
) -> Result<BTreeMap<String, IncidentDef>, String> {
    let mut here = BTreeMap::new();
    for (story, steps) in stories {
        for (step, mut value) in steps {
            let id = format!("{story}_{step}");
            let place = value.as_object_mut().and_then(|step| step.remove("airport"));
            let place = place.ok_or_else(|| format!("stories.json: {id} happens nowhere"))?;
            if place != airport {
                continue;
            }
            names.number(&mut value).map_err(|error| format!("stories.json: {id}: {error}"))?;
            let def: IncidentDef = serde_json::from_value(value)
                .map_err(|error| format!("stories.json: {id}: {error}"))?;
            here.insert(id, IncidentDef { story: Some(story.clone()), ..def });
        }
    }
    Ok(here)
}
