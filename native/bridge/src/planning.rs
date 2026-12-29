//! Gestures to parts.

use godot::prelude::*;
use sim::grid::{Cell, Dir};
use sim::part::{PartKind, PartSpec};
use sim::planner;
use sim::rule::Rule;
use sim::{Command, CommandError};

use crate::SimWorld;
use crate::convert::{from_variant, to_dictionary, to_variant};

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
    /// a command or "", `last` is where the belt before it ended, `turns`, and with a `stop` the field `stop_at`. See `sim::planner::drag`.
    #[func]
    fn plan_drag(
        &self,
        kind: i64,
        samples: Array<Vector2i>,
        turned: bool,
        dir: i64,
        last: Vector2i,
    ) -> VarDictionary {
        let samples: Vec<Cell> = samples.iter_shared().map(cell).collect();
        let layout = &self.world().layout;
        let path = planner::trace(layout, &samples, turned);
        let dir = Dir::from_index(dir as usize);
        let drag = planner::drag(layout, kind_of(kind), &path, dir, Some(cell(last)));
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

    /// The fields that parts would cover, two numbers for each.
    #[func]
    fn cells_of(&self, parts: Array<Variant>) -> PackedInt32Array {
        let Ok(specs) = from_variant::<Vec<PartSpec>>(&parts.to_variant()) else {
            return PackedInt32Array::new();
        };
        let cells = specs.iter().flat_map(PartSpec::cells);
        cells.flat_map(|cell| [i32::from(cell.x), i32::from(cell.y)]).collect()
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
        is_turned: bool,
    ) -> Array<Variant> {
        let dir = Dir::from_index(dir as usize);
        let spec = planner::machine(&self.world().layout, kind_of(kind), cell(at), dir, mirror);
        let spec = if is_chosen { spec.mirrored(mirror) } else { spec };
        let spec = if is_turned { spec } else { planner::facing(&self.world().layout, spec) };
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

    /// A scanner of the player with its second look and the way back, to be laid again. Empty when there is none.
    #[func]
    fn screening(&self) -> Array<Variant> {
        hand_over(planner::screening(&self.world().layout))
    }

    /// Money an edit costs, negative when some comes back. 0 when it is not possible.
    #[func]
    fn cost_of(&self, command: VarDictionary) -> i64 {
        match from_variant::<Command>(&command.to_variant()) {
            Ok(Command::Edit { remove, place }) => self.world().price(&remove, &place),
            _ => 0,
        }
    }
}
