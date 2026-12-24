//! Gestures to parts, and plans that draw themselves.

use godot::prelude::*;
use prover::bot::{self, Mind, Wish};
use prover::stress;
use serde::Serialize;
use sim::grid::{Cell, Dir};
use sim::part::{PartKind, PartSpec};
use sim::planner;
use sim::rule::Rule;
use sim::{Command, CommandError};

use crate::SimWorld;
use crate::convert::{from_variant, to_dictionary, to_variant};

#[derive(Serialize)]
struct BotPlan {
    parcels: Vec<usize>,
    stands: Vec<(u8, u8)>,
    machine: Command,
}

/// What the bot would do with the pages of the night. No contract means "not tonight".
#[derive(Serialize)]
struct BotNight {
    contract: Option<String>,
    unlocks: Vec<usize>,
    works: Vec<String>,
}

pub fn cell(cell: Vector2i) -> Cell {
    Cell::new(cell.x as i16, cell.y as i16)
}

fn kind_of(index: i64) -> PartKind {
    PartKind::ALL[index as usize]
}

fn hand_over(specs: Vec<PartSpec>) -> Array<Variant> {
    specs.iter().map(to_variant).collect()
}

#[godot_api(secondary)]
impl SimWorld {
    /// Belts of a drag that was seen at these fields: `place`, `stop` and `problem` as an error of
    /// a command or "", `turns`, and with a `stop` the field `stop_at`. See `sim::planner::drag`.
    #[func]
    fn plan_drag(
        &self,
        kind: i64,
        samples: Array<Vector2i>,
        turned: bool,
        dir: i64,
    ) -> VarDictionary {
        let samples: Vec<Cell> = samples.iter_shared().map(cell).collect();
        let path = planner::follow(&samples, turned);
        let dir = Dir::from_index(dir as usize);
        let drag = planner::drag(&self.world().layout, kind_of(kind), &path, dir);
        let turns = drag.turns.iter().map(|at| Vector2i::new(at.x.into(), at.y.into()));
        let field = |at: Cell| Vector2i::new(at.x.into(), at.y.into());
        vdict! {
            "place" => &hand_over(drag.place),
            "stop_at" => drag.stop_at.map_or(Vector2i::ZERO, field),
            "stop" => drag.stop.map_or("", CommandError::code),
            "problem" => drag.problem.map_or("", CommandError::code),
            "turns" => &turns.collect::<Array<Vector2i>>(),
        }
    }

    /// Where something stands that these parts cannot be built over, `otherwise` where nothing does.
    #[func]
    fn blocker(&self, command: VarDictionary, otherwise: Vector2i) -> Vector2i {
        let Ok(Command::Edit { place, .. }) = from_variant::<Command>(&command.to_variant()) else {
            return otherwise;
        };
        let at = self.world().blocker(&place);
        at.map_or(otherwise, |at| Vector2i::new(at.x.into(), at.y.into()))
    }

    /// What a rule would do at a part: `bags`, the flight of each of the last ones that came by and
    /// whether it would leave (1) or not (0), the oldest first, with -1 for a flight nobody has read;
    /// `day` and `of_day`, how many bags of the day are meant and how many there are, 0 when the
    /// rule asks something that only shows below.
    #[func]
    fn preview_rule(&self, at: Vector2i, rule: VarDictionary) -> VarDictionary {
        let rule: Rule = from_variant(&rule.to_variant()).unwrap_or_default();
        let preview = self.world().preview(cell(at), &rule);
        let bags = preview.bags.iter().flat_map(|(bag, leaves)| {
            [if bag.read { i32::from(bag.flight) } else { -1 }, i32::from(*leaves)]
        });
        let (day, of_day) = preview.day.unwrap_or_default();
        vdict! {
            "bags" => &bags.collect::<PackedInt32Array>(),
            "day" => i64::from(day),
            "of_day" => i64::from(of_day),
        }
    }

    /// The new parts of an edit with the rules that are clear from where they lead, see
    /// `World::with_rules`.
    #[func]
    fn with_rules(&self, command: VarDictionary, by_gate: bool) -> Array<Variant> {
        match from_variant::<Command>(&command.to_variant()) {
            Ok(Command::Edit { remove, place }) => {
                hand_over(self.world().with_rules(&remove, place, by_gate))
            }
            _ => Array::new(),
        }
    }

    /// A sorter loop between two corners as `remove`, `place` and `problem`. One that is drawn over
    /// an old loop takes its place and keeps its exits.
    #[func]
    fn plan_ring(&self, from: Vector2i, to: Vector2i, clockwise: bool) -> VarDictionary {
        let layout = &self.world().layout;
        let plan = planner::ring_over(layout, cell(from), cell(to), clockwise);
        let mut answer = to_dictionary(&Command::Edit { remove: plan.remove, place: plan.place });
        answer.set("problem", plan.problem.map_or("", CommandError::code));
        answer
    }

    /// Both stations of an express cart.
    #[func]
    fn plan_cart(&self, from: Vector2i, to: Vector2i, turns: i64) -> Array<Variant> {
        let layout = &self.world().layout;
        hand_over(planner::cart_between(layout, cell(from), cell(to), turns as usize))
    }

    /// Where bags get into the machines of a plan and where they leave them: four numbers for each
    /// way, the field in front of it, the direction the bags go there, and 1 for a way in.
    #[func]
    fn ways_of(&self, parts: Array<Variant>) -> PackedInt32Array {
        let Ok(specs) = from_variant::<Vec<PartSpec>>(&parts.to_variant()) else {
            return PackedInt32Array::new();
        };
        let machines = specs
            .iter()
            .filter(|spec| !spec.kind.is_belt() && (!spec.kind.is_track() || spec.kind.has_rule()));
        let ways = machines.flat_map(|spec| {
            let entries = if spec.kind.is_track() { Vec::new() } else { spec.entries() };
            let ins = entries.into_iter().map(|port| (port, port.side.back(), 1));
            ins.chain(spec.exits().into_iter().map(|port| (port, port.side, 0)))
        });
        ways.flat_map(|(port, dir, is_in)| {
            let field = port.cell.step(port.side);
            [i32::from(field.x), i32::from(field.y), dir as i32, is_in]
        })
        .collect()
    }

    /// A machine under the pointer. Its side turns to a belt that waits there, unless the player
    /// chose the side.
    #[func]
    fn plan_machine(
        &self,
        kind: i64,
        at: Vector2i,
        dir: i64,
        mirror: bool,
        is_chosen: bool,
    ) -> Array<Variant> {
        let dir = Dir::from_index(dir as usize);
        let spec = planner::machine(&self.world().layout, kind_of(kind), cell(at), dir, mirror);
        let spec = if is_chosen { spec.mirrored(mirror) } else { spec };
        hand_over(vec![spec])
    }

    /// Copies of `parts` with `anchor` on `target`, turned right `turns` times.
    #[func]
    fn plan_copy(
        &self,
        parts: Array<Variant>,
        anchor: Vector2i,
        target: Vector2i,
        turns: i64,
    ) -> Array<Variant> {
        match from_variant::<Vec<PartSpec>>(&parts.to_variant()) {
            Ok(specs) => {
                hand_over(planner::moved(&specs, cell(anchor), cell(target), turns as usize))
            }
            Err(problem) => {
                godot_error!("not a list of parts: {problem}");
                Array::new()
            }
        }
    }

    /// Everything of the player that touches a rectangle of cells.
    #[func]
    fn parts_in(&self, area: Rect2i) -> Array<Variant> {
        let layout = &self.world().layout;
        let inside = |spec: &PartSpec| {
            let mut cells = spec.cells();
            cells.any(|cell| area.contains_point(Vector2i::new(cell.x.into(), cell.y.into())))
        };
        let specs = layout.iter().map(|(_, part)| &part.spec);
        hand_over(specs.filter(|spec| !spec.kind.is_fixed() && inside(spec)).cloned().collect())
    }

    /// Money an edit costs, negative when some comes back. 0 when it is not possible.
    #[func]
    fn cost_of(&self, command: VarDictionary) -> i64 {
        match from_variant::<Command>(&command.to_variant()) {
            Ok(Command::Edit { remove, place }) => self.world().price(&remove, &place),
            _ => 0,
        }
    }

    /// Lets the bot sign, unlock and build for the coming day.
    #[func]
    fn let_bot_prepare(&mut self) {
        let world = self.world_mut();
        bot::prepare(world, None, Mind::Open);
    }

    /// What the bot would sign and build tonight, and the unlock groups it would take. A `wish` is a
    /// contract it works towards, "" for none.
    #[func]
    fn bot_night(&self, #[opt(default = "")] wish: GString) -> VarDictionary {
        let world = self.world();
        let mut trial = world.clone();
        let contract = wish.to_string();
        let wish = Some(Wish { contract: &contract, keeps_room: false });
        bot::prepare(&mut trial, wish.filter(|_| !contract.is_empty()), Mind::Open);
        let mut signed = trial.books.signed.iter().map(|signed| signed.contract.clone());
        let contract = signed.find(|contract| !world.books.has_signed(contract));
        let unlocks = trial.books.groups[world.books.groups.len()..].to_vec();
        let works = trial.books.works[world.books.works.len()..].to_vec();
        to_dictionary(&BotNight { contract, unlocks, works })
    }

    /// The bot's plan for the coming day: `parcels` to buy, `stands` as pairs of flight and
    /// gate, then an edit command under `machine`.
    #[func]
    fn bot_plan(&self) -> VarDictionary {
        let world = self.world();
        let mut trial = world.clone();
        bot::prepare_ground(&mut trial);
        let land = trial.layout.owned_parcels().iter().zip(world.layout.owned_parcels());
        let bought = land.enumerate().filter(|(_, (after, before))| **after && !**before);
        let parcels: Vec<usize> = bought.map(|(parcel, _)| parcel).collect();
        let flights = trial.flights.active();
        let moved = flights.filter(|(id, flight)| world.flights.get(*id).stand != flight.stand);
        let stands: Vec<(u8, u8)> = moved.map(|(id, flight)| (id, flight.stand)).collect();
        bot::build_best(&mut trial, Mind::Open);
        let specs = trial.layout.iter().map(|(_, part)| part.spec.clone());
        let place = specs.filter(|spec| !spec.kind.is_fixed()).collect();
        let machine = bot::rebuild(world, place);
        to_dictionary(&BotPlan { parcels, stands, machine })
    }

    /// The machine of the performance budget instead of an airport. For the bench tool. Returns
    /// the size of its floor.
    #[func]
    fn begin_stress(&mut self, blocks: i64) -> Vector2i {
        let content = self.content.clone().expect("call read_content first");
        let world = stress::world(&content, blocks as i16).expect("the stress machine fits");
        let (width, height) = world.layout.size();
        self.world = Some(world);
        Vector2i::new(i32::from(width), i32::from(height))
    }
}
