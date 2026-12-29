//! Buffers for MultiMeshes: parts, bags, trays, carts and belts.

use godot::prelude::*;
use picture::geometry::Window;
use picture::models;
use picture::snapshot::Look;
use sim::layout::Part;
use sim::part::{PartKind, PartSpec};

use crate::SimWorld;
use crate::convert::{from_variant, to_dictionary, to_variant};

#[godot_api(secondary)]
impl SimWorld {
    /// Names of the models in `assets/models/machines.glb` that parts are made of.
    #[func]
    fn model_names() -> PackedStringArray {
        models::names().iter().map(GString::from).collect()
    }

    /// Sorts all parts by model. Call after every change of the machine.
    #[func]
    fn build_models(&mut self) {
        self.models = models::build(self.world());
    }

    /// The models of parts that are not built yet, in the same order as `model_names`. Each
    /// entry is a buffer for a MultiMesh.
    #[func]
    fn preview_models(&self, place: Array<Variant>) -> Array<PackedFloat32Array> {
        let specs = from_variant::<Vec<PartSpec>>(&place.to_variant()).unwrap_or_default();
        let groups = models::preview(self.world(), &specs);
        groups.iter().map(|group| PackedFloat32Array::from(group.buffer.as_slice())).collect()
    }

    /// Transform (12) and custom data (4) for each instance of a model.
    #[func]
    fn model_buffer(&self, model: i64) -> PackedFloat32Array {
        PackedFloat32Array::from(self.models[model as usize].buffer.as_slice())
    }

    /// Cells of those instances: x, y for each.
    #[func]
    fn model_cells(&self, model: i64) -> PackedInt32Array {
        let cells = &self.models[model as usize].cells;
        cells.iter().flat_map(|cell| [i32::from(cell.x), i32::from(cell.y)]).collect()
    }

    /// How many instances of a model stand on each square of the floor, in their order.
    #[func]
    fn model_chunks(&self, model: i64) -> PackedInt32Array {
        self.models[model as usize].chunks.iter().map(|count| *count as i32).collect()
    }

    /// Colors and symbols per flight id.
    #[func]
    fn set_look(&mut self, flights: PackedColorArray, symbols: PackedInt32Array) {
        let color = |color: &Color| [color.r, color.g, color.b];
        let symbols = symbols.as_slice().iter().map(|symbol| *symbol as u8);
        self.look = Look { flights: flights.as_slice().iter().map(color).zip(symbols).collect() };
    }

    /// Prepares the buffers below from the present state, for bags on a piece of the ground.
    #[func]
    fn take_snapshot(&mut self, window: Rect2) {
        self.take_snapshot_round(window, 0, 1);
    }

    /// The same in several rounds, `round` from 0 to `rounds` - 1. Until the last one the buffers hold the
    /// picture before.
    #[func]
    fn take_snapshot_round(&mut self, window: Rect2, round: i64, rounds: i64) {
        let end = window.end();
        let window = Window { from: (window.position.x, window.position.y), to: (end.x, end.y) };
        let world = self.world.as_ref().expect("call begin or resume first");
        self.snapshot.build_round(world, &self.look, window, round as usize, rounds as usize);
    }

    /// How many bags of a kind are in the last snapshot.
    #[func]
    fn bags_shown(&self, kind: i64) -> i64 {
        self.snapshot.bags[kind as usize].count() as i64
    }

    #[func]
    fn trays_shown(&self) -> i64 {
        self.snapshot.trays.count() as i64
    }

    /// Bags with a ribbon in the last snapshot: kind, flight, and the place and direction of each.
    #[func]
    fn ribbons(&self) -> Array<VarDictionary> {
        let all = self.snapshot.ribbons.iter().map(|ribbon| {
            let kind = to_variant(&ribbon.kind);
            let (at, dir) = (Vector3::from_array(ribbon.at), Vector3::from_array(ribbon.dir));
            vdict! {"kind" => &kind, "flight" => i64::from(ribbon.flight), "at" => at, "dir" => dir}
        });
        all.collect()
    }

    /// The last bag of all, see `sim::farewell`. Empty on every other day.
    #[func]
    fn farewell(&self) -> VarDictionary {
        self.world().farewell().as_ref().map(to_dictionary).unwrap_or_default()
    }

    /// Runs a copy of the airport `steps` further ahead, and tells for each step where the last bag is then,
    /// (-1, -1) for nowhere. Empty once its end is known. The first call takes the copy, `farewell_known` drops it.
    #[func]
    fn farewell_ahead(&mut self, steps: i64) -> PackedVector2Array {
        let world = self.world.as_ref().expect("call begin or resume first");
        let ahead = self.ahead.get_or_insert_with(|| world.clone());
        let mut places = PackedVector2Array::new();
        for _ in 0..steps {
            let Some(farewell) = ahead.farewell().filter(|farewell| farewell.end.is_none()) else {
                break;
            };
            let at = farewell
                .at
                .map_or(Vector2::new(-1.0, -1.0), |at| Vector2::new(at.x as f32, at.y as f32));
            places.push(at);
            ahead.step();
        }
        places
    }

    #[func]
    fn farewell_known(&mut self) {
        self.ahead = None;
    }

    /// The bags of a kind in the last snapshot and free room behind them, see `picture::batch`.
    #[func]
    fn bag_buffer(&self, kind: i64) -> PackedFloat32Array {
        PackedFloat32Array::from(self.snapshot.bags[kind as usize].buffer())
    }

    #[func]
    fn tray_buffer(&self) -> PackedFloat32Array {
        PackedFloat32Array::from(self.snapshot.trays.buffer())
    }

    #[func]
    fn belt_buffer(&self) -> PackedFloat32Array {
        PackedFloat32Array::from(self.snapshot.belts.as_slice())
    }

    /// Every place where a queue begins: x, y, bags that stand behind it.
    #[func]
    fn jams(&self) -> PackedInt32Array {
        let jams = self.world().jams();
        jams.into_iter()
            .flat_map(|jam| [i32::from(jam.cell.x), i32::from(jam.cell.y), jam.bags as i32])
            .collect()
    }

    /// Every tower: x, y, direction, bags inside, and the place of the one that came in last.
    #[func]
    fn towers(&self) -> PackedInt32Array {
        let layout = &self.world().layout;
        let towers = layout.iter().filter(|(_, part)| part.spec.kind == PartKind::Tower);
        let row = |part: &Part| {
            let (spec, stock) = (&part.spec, &part.node.stock);
            let last = stock.last().map_or(0, |stowed| i32::from(stowed.slot));
            let (x, y) = (i32::from(spec.cell.x), i32::from(spec.cell.y));
            [x, y, spec.dir.index() as i32, stock.len() as i32, last]
        };
        towers.flat_map(|(_, part)| row(part)).collect()
    }

    /// The parts of one kind as they were ordered.
    #[func]
    fn parts_of(&self, kind: i64) -> Array<Variant> {
        let kind = PartKind::ALL[kind as usize];
        let specs = self.world().layout.iter().map(|(_, part)| &part.spec);
        specs.filter(|spec| spec.kind == kind).map(to_variant).collect()
    }

    #[func]
    fn carts_shown(&self) -> i64 {
        self.snapshot.carts.count() as i64
    }

    #[func]
    fn cart_buffer(&self) -> PackedFloat32Array {
        PackedFloat32Array::from(self.snapshot.carts.buffer())
    }

    /// Per cart on its way: x and y of its first station, the share of the way that is behind it
    /// now, and the one at the last snapshot.
    #[func]
    fn cart_riders(&self) -> PackedFloat32Array {
        PackedFloat32Array::from(self.snapshot.riders.as_slice())
    }
}
