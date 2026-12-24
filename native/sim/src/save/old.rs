//! Saves and codes from before things had names. Their numbers mean places in the airport files of that
//! time, and `numbers.json` keeps those. It never changes again.
//!
//! Some floors were redrawn before that: what was built on them fits nowhere. The career goes on from
//! the night before the saved day, with an empty floor and the full price of the old machine in the
//! till. The shop may sell other parts now, so all stamps come back as well.

use std::collections::BTreeMap;

use serde::Deserialize;
use serde_json::Value;

use crate::books::{Books, Signed};
use crate::content::{Content, Names};
use crate::layout::Layout;
use crate::part::PartKind;
use crate::save::{Save, Settled, VERSION};
use crate::scenario::CAREER;
use crate::wish::Wishes;
use crate::world::Time;

/// From this version on saves know what their numbers stand for.
const NAMED: u32 = 5;
/// From this one on they know the scenario.
const DEALT: u32 = 6;

#[derive(Deserialize)]
struct Numbered {
    /// Saves of an older version stood on another floor.
    since: u32,
    #[serde(flatten)]
    names: Names,
}

fn numbered(airport: &str) -> Option<Numbered> {
    let all: BTreeMap<String, Numbered> =
        serde_json::from_str(include_str!("numbers.json")).expect("a test reads it");
    all.into_iter().find_map(|(id, numbered)| (id == airport).then_some(numbered))
}

/// What the numbers of an airport meant when nothing had a name.
pub(crate) fn names_of(airport: &str) -> Names {
    numbered(airport).map(|numbered| numbered.names).unwrap_or_default()
}

pub(super) fn read(content: &Content, version: u32, text: &str) -> Result<Save, serde_json::Error> {
    let mut file: Value = serde_json::from_str(text)?;
    if version < NAMED {
        let numbered = numbered(&content.airport.id).filter(|numbered| version >= numbered.since);
        let Some(Numbered { names, .. }) = numbered else {
            return Ok(empty_hall(content, serde_json::from_value(file)?));
        };
        give_names(content, names, &mut file);
    }
    if version < DEALT {
        give_scenario(&mut file);
    }
    give_incidents(&mut file);
    file["version"] = VERSION.into();
    serde_json::from_value(file)
}

/// Until version 6 a day had one trouble of five kinds, and at most one belt that smoked.
fn give_incidents(file: &mut Value) {
    let (trouble, failing) = (file["trouble"].take(), file["failing"].take());
    let Value::Object(mut effect) = trouble else { return };
    let Some(Value::String(kind)) = effect.remove("what") else { return };
    let does = match kind.as_str() {
        "fog" => "later",
        "gate_change" => "other_gate",
        "motor" => "stop_belt",
        "strike" => "close_desks",
        _ => "crowd",
    };
    if let Some(cell) = failing.get("cell") {
        effect.insert("cell".into(), cell.clone());
    }
    let new = serde_json::json!({"by": kind, "number": 0, "do": does});
    if let Value::Object(new) = new {
        effect.extend(new);
    }
    file["incidents"] = serde_json::json!([{"id": kind}]);
    file["effects"] = serde_json::json!([effect]);
}

/// The books of version 5 and older said which of three ways to play this was, the oldest nothing.
fn give_scenario(file: &mut Value) {
    let mode = &file["books"]["mode"];
    let scenario = mode["is"].as_str().unwrap_or(CAREER).to_owned();
    let deal = mode["date"].as_u64().unwrap_or(0);
    file["scenario"] = scenario.into();
    file["deal"] = deal.into();
}

/// Everything version 5 had and those before it had not. Older ones lack more, and all of that is
/// optional.
fn give_names(content: &Content, names: Names, file: &mut Value) {
    let land = owned(&file["parcels"], &names, content);
    let works = file["books"]["works"].as_array().into_iter().flatten();
    let works = works.filter_map(|id| content.work(id.as_str()?));
    let works: BTreeMap<&str, u32> = works.map(|work| (work.id.as_str(), work.cost)).collect();
    let layout = Layout::new(&content.airport);
    let by_cell = |counts: &Value| -> Value {
        let counts: Vec<(usize, u32)> = Vec::deserialize(counts).unwrap_or_default();
        let cells = counts.into_iter().filter(|(index, _)| *index < layout.cell_count());
        cells.map(|(index, count)| serde_json::json!([layout.cell_at(index), count])).collect()
    };
    let (heat, passes) = (by_cell(&file["heat"]), by_cell(&file["passes"]));
    let Some(file) = file.as_object_mut() else { return };
    file.remove("parcels");
    let new = serde_json::json!({
        "revision": 0, "names": names, "land": land, "works": works,
        "heat": heat, "passes": passes,
    });
    if let Value::Object(new) = new {
        file.extend(new);
    }
}

/// Land by name with the price of today.
fn owned(parcels: &Value, names: &Names, content: &Content) -> BTreeMap<String, u32> {
    let parcels = parcels.as_array().into_iter().flatten();
    let owned = parcels.zip(&names.parcels).filter(|(owned, _)| **owned == Value::Bool(true));
    let price = |name: &String| {
        let land = content.airport.parcels.iter().find(|parcel| parcel.id == *name);
        land.map_or(0, |parcel| parcel.cost)
    };
    let priced = owned.map(|(_, name)| (name.clone(), price(name)));
    // Nobody paid for the ground an airport starts on.
    priced.filter(|(_, cost)| *cost > 0).collect()
}

/// What of a save from another floor still means something.
#[derive(Deserialize)]
struct OldSave {
    seed: u64,
    clock: u32,
    books: OldBooks,
    parcels: Value,
    parts: Vec<OldPart>,
}

#[derive(Deserialize)]
struct OldBooks {
    day: u32,
    money: u32,
    stamps: u32,
    groups: Vec<usize>,
    signed: Vec<OldSigned>,
    finished: bool,
    medals: [u8; 3],
}

#[derive(Deserialize)]
struct OldSigned {
    contract: String,
    met: bool,
    stamped: bool,
}

#[derive(Deserialize)]
struct OldPart {
    kind: PartKind,
}

fn empty_hall(content: &Content, old: OldSave) -> Save {
    let parts = old.parts.iter().map(|part| content.part(part.kind).cost);
    let settled = Settled {
        parts: old.parts.iter().filter(|part| !part.kind.is_fixed()).count() as u32,
        money: parts.sum(),
        stamps: old.books.groups.len() as u32,
        day_again: true,
    };
    let signed = old.books.signed.into_iter();
    let signed = signed.map(|OldSigned { contract, met, stamped }| Signed {
        contract,
        met,
        stamped,
        missed: 0,
        good: 0,
    });
    let books = Books {
        day: old.books.day,
        money: old.books.money.saturating_add(settled.money),
        stamps: old.books.stamps.saturating_add(settled.stamps),
        finished: old.books.finished,
        medals: old.books.medals,
        signed: signed.collect(),
        ..Books::new(content)
    };
    let names = Names::of(&content.airport);
    Save {
        version: VERSION,
        airport: content.airport.id.clone(),
        revision: 0,
        scenario: CAREER.to_owned(),
        deal: 0,
        land: owned(&old.parcels, &names, content),
        works: BTreeMap::new(),
        names,
        seed: old.seed,
        clock: old.clock,
        now: 0,
        time: Time::Night,
        books,
        parts: Vec::new(),
        bags: Vec::new(),
        next_serial: 0,
        lines: Vec::new(),
        trays: Vec::new(),
        queues: Vec::new(),
        holdups: Default::default(),
        flights: BTreeMap::new(),
        heat: Vec::new(),
        passes: Vec::new(),
        incidents: Vec::new(),
        effects: Vec::new(),
        fuse: Default::default(),
        wishes: Wishes::default(),
        log: Vec::new(),
        settled,
    }
}
