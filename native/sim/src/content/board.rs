//! The Model Room: `content/boards.json` says which boards lie in which drawer and what holds for all of
//! them, and each is a small file of its own, `content/boards/<id>.json`. A board becomes an airport with one
//! contract for all its flights and the scenario [`BOARD`], so every rule holds there as everywhere else.

use std::collections::{BTreeMap, BTreeSet};

use serde::Deserialize;
use serde_json::{Map, Value, json};

use crate::content::{Content, parse, sum};
use crate::scenario::{BOARD, Ruleset, Scenario};

/// More than any machine on a table costs. Nobody pays here, the price is only read.
const PURSE: u32 = 1_000_000;
/// The one contract of a board. What a board asks beside "every bag" stands in its file as `contract`.
const ALL_BAGS: &str = "all";
/// How the flights of a board look, in their order: colour, symbol, airline.
const LOOKS: [(&str, u8, &str); 8] = [
    ("c1b508", 1, "puddle_hopper"),
    ("2f7de1", 2, "grey_goose"),
    ("f97316", 7, "parcel_pigeon"),
    ("2fb36b", 5, "lumen_lines"),
    ("8b5cf6", 21, "royal_teacup"),
    ("eb005f", 18, "grey_goose"),
    ("56c6f0", 15, "lumen_lines"),
    ("a3d12e", 24, "puddle_hopper"),
];

/// `content/boards.json`.
#[derive(Clone, Debug, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Room {
    pub rules: Ruleset,
    pub drawers: Vec<Drawer>,
}

#[derive(Clone, Debug, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Drawer {
    /// The last airport whose parts its boards use. It opens when the career got there.
    pub needs: String,
    /// So many boards of the drawer before have to be solved.
    pub solved: usize,
    pub boards: Vec<String>,
}

/// What a file of a board says about playing it.
#[derive(Clone, Debug, Default, Deserialize)]
#[serde(default, deny_unknown_fields)]
struct Asks {
    /// Flights may be sent to other gates.
    moves_gates: bool,
    most_changes: Option<u32>,
    keeps_machine: bool,
    is_silent: bool,
}

impl Room {
    pub fn read(text: &str) -> Result<Self, String> {
        let room: Self = parse("boards.json", text)?;
        let mut seen = BTreeSet::new();
        for (place, drawer) in room.drawers.iter().enumerate() {
            let before = place.checked_sub(1).map_or(0, |before| room.drawers[before].boards.len());
            if drawer.solved > before {
                return Err(format!("boards.json: drawer {} never opens", place + 1));
            }
            if let Some(twice) = drawer.boards.iter().find(|id| !seen.insert(*id)) {
                return Err(format!("boards.json: {twice} is there twice"));
            }
        }
        Ok(room)
    }

    pub fn boards(&self) -> impl Iterator<Item = &String> {
        self.drawers.iter().flat_map(|drawer| &drawer.boards)
    }
}

impl Content {
    /// A board, ready to be played as the scenario [`BOARD`]. `text` gives the text of a file in `content/`.
    pub fn read_board<Text: AsRef<str>>(
        id: &str,
        text: impl Fn(&str) -> Text,
    ) -> Result<Self, String> {
        let room = Room::read(text("boards.json").as_ref())?;
        let file = format!("boards/{id}.json");
        let mut board: Map<String, Value> = parse(&file, text(&file))?;
        let asks = board.remove("asks").unwrap_or_else(|| json!({}));
        let asks: Asks =
            serde_json::from_value(asks).map_err(|error| format!("{file}: {error}"))?;
        let mut rules = room.rules;
        if asks.moves_gates {
            rules.orders.insert(crate::command::OrderKind::MoveFlight);
        }
        rules.most_changes = asks.most_changes;
        rules.keeps_machine = asks.keeps_machine;
        rules.is_silent = asks.is_silent;
        let scenario = Scenario { rules, changes: Vec::new() };
        let airport = airport_of(id, board).ok_or_else(|| format!("{file}: no board"))?;
        let mut content = Self::of(id, airport, BTreeMap::new(), &text)?;
        // Boards do not care what happens at airports: nothing else may change their edition.
        content.revision = sum(&(&content.parts, &content.bags, &content.airport, &scenario));
        content.scenarios.insert(BOARD.to_owned(), scenario);
        content.dealt(BOARD, 0).ok_or_else(|| format!("{file}: no such scenario"))
    }
}

/// The airport file a board stands for. `None` when its lists are no lists.
fn airport_of(id: &str, mut board: Map<String, Value>) -> Option<Value> {
    let size = board.get("size")?.as_array()?.clone();
    let floors = board.get("floors").and_then(Value::as_u64).unwrap_or(1);
    let land = (0..floors).map(|floor| {
        let row = floor * crate::grid::UPSTAIRS as u64;
        json!({"id": format!("floor_{floor}"), "area": [0, row, size[0], size[1]], "cost": 0})
    });
    let land: Vec<Value> = land.collect();
    let mut codes = Vec::new();
    for (place, flight) in board.get_mut("flights")?.as_array_mut()?.iter_mut().enumerate() {
        let flight = flight.as_object_mut()?;
        let code = flight.get("code")?.clone();
        let (color, symbol, airline) = LOOKS[place % LOOKS.len()];
        let number = format!("{} {}", code.as_str()?, place + 1);
        fill(
            flight,
            json!({"number": number, "to": "", "color": color, "symbol": symbol, "airline": airline}),
        );
        codes.push(code);
    }
    let mut contract = json!({
        "id": ALL_BAGS, "airline": LOOKS[0].2, "flights": codes, "day": 1, "target": 100, "reward": 0, "stamps": 0,
    });
    if let Some(Value::Object(more)) = board.remove("contract") {
        contract.as_object_mut()?.extend(more);
    }
    fill(
        &mut board,
        json!({
            "id": id, "security": false, "clock": [540, 600], "money": PURSE, "fee": 0, "parcels": land,
            "unlocks": [], "contracts": [contract], "signed": [ALL_BAGS], "goal": 1,
            "medals": {"on_time": [1, 2, 3], "compact": [1, 2, 3], "energy": [3, 2, 1]},
        }),
    );
    Some(Value::Object(board))
}

/// Adds what is not there yet.
fn fill(table: &mut Map<String, Value>, more: Value) {
    for (key, value) in more.as_object().into_iter().flatten() {
        table.entry(key).or_insert_with(|| value.clone());
    }
}
