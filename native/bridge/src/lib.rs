//! The Godot side of the simulation. Every method translates its arguments, calls `sim` and
//! translates the result. A rule that turns up in here is in the wrong crate.

mod convert;
mod planning;

use std::sync::Arc;

use godot::prelude::*;
use sim::bag::BagKind;
use sim::content::Content;
use sim::flight::Phase;
use sim::geometry::Window;
use sim::models::{self, Group};
use sim::part::{PartId, PartKind, PartSpec};
use sim::snapshot::{Look, Snapshot};
use sim::world::{Time, World};
use sim::{Command, advice};

use convert::{from_variant, to_dictionary, to_variant};

struct BelowDepartures;

#[gdextension]
unsafe impl ExtensionLibrary for BelowDepartures {}

/// One airport. Create it, call `read_content`, then `begin` or `resume`.
#[derive(GodotClass)]
#[class(init, base = RefCounted)]
struct SimWorld {
    content: Option<Arc<Content>>,
    world: Option<World>,
    snapshot: Snapshot,
    look: Look,
    models: Vec<Group>,
}

#[derive(serde::Serialize)]
struct FlightView {
    id: u8,
    stand: u8,
    phase: Phase,
    open: u32,
    close: u32,
    planned: u32,
    checked_in: u32,
    loaded: u32,
    lost: u32,
}

#[derive(serde::Serialize)]
struct PartView {
    id: PartId,
    #[serde(flatten)]
    spec: PartSpec,
    cost: u32,
    /// Sides from which bags come in.
    entries: usize,
}

impl SimWorld {
    fn world(&self) -> &World {
        self.world.as_ref().expect("call begin or resume first")
    }

    fn world_mut(&mut self) -> &mut World {
        self.world.as_mut().expect("call begin or resume first")
    }
}

#[godot_api]
impl SimWorld {
    #[func]
    fn version() -> GString {
        GString::from(sim::version())
    }

    /// Names of part kinds in the order of their numbers in `parts`.
    #[func]
    fn part_kinds() -> PackedStringArray {
        PartKind::ALL.iter().map(name_of).collect()
    }

    /// Names of bag kinds in the order of `bag_buffer`.
    #[func]
    fn bag_kinds() -> PackedStringArray {
        BagKind::ALL.iter().map(name_of).collect()
    }

    // Start, save, load

    /// Takes the texts of the content files. Returns what is wrong with them, or "".
    #[func]
    fn read_content(
        &mut self,
        parts: GString,
        bags: GString,
        airlines: GString,
        airport: GString,
    ) -> GString {
        let [parts, bags, airlines, airport] =
            [parts, bags, airlines, airport].map(|text| text.to_string());
        match Content::parse(&parts, &bags, &airlines, &airport) {
            Ok(content) => {
                self.content = Some(Arc::new(content));
                GString::new()
            }
            Err(problem) => GString::from(problem.as_str()),
        }
    }

    #[func]
    fn begin(&mut self, seed: i64) {
        let content = self.content.clone().expect("call read_content first");
        self.world = Some(World::new(content, seed as u64));
        self.snapshot.cut();
    }

    /// Continues a saved game. Returns what is wrong with the save, or "".
    #[func]
    fn resume(&mut self, save: GString) -> GString {
        let content = self.content.clone().expect("call read_content first");
        match World::from_json(content, &save.to_string()) {
            Ok(world) => {
                self.world = Some(world);
                self.snapshot.cut();
                GString::new()
            }
            Err(error) => GString::from(format!("{error:?}").as_str()),
        }
    }

    #[func]
    fn save_text(&self) -> GString {
        GString::from(self.world().to_json().as_str())
    }

    #[func]
    fn replay_text(&self) -> GString {
        let text = serde_json::to_string(&self.world().replay()).unwrap_or_default();
        GString::from(text.as_str())
    }

    // Play

    /// Applies a command. Returns the reason when it is refused, or "".
    #[func]
    fn apply(&mut self, command: VarDictionary) -> GString {
        match from_variant::<Command>(&command.to_variant()) {
            Ok(command) => code(self.world_mut().apply(command)),
            Err(problem) => GString::from(problem.as_str()),
        }
    }

    /// Like `apply`, but only looks whether it would work.
    #[func]
    fn check(&self, command: VarDictionary) -> GString {
        match from_variant::<Command>(&command.to_variant()) {
            Ok(command) => code(self.world().check(&command)),
            Err(problem) => GString::from(problem.as_str()),
        }
    }

    #[func]
    fn step(&mut self, count: i64) {
        let world = self.world_mut();
        (0..count).for_each(|_| world.step());
    }

    // What happened

    #[func]
    fn events(&mut self) -> Array<Variant> {
        self.world_mut().drain_events().iter().map(to_variant).collect()
    }

    /// Small movements since the last call: x, y and the kind of motion for each.
    #[func]
    fn motions(&mut self) -> PackedInt32Array {
        let motions = self.world_mut().drain_motions();
        motions
            .iter()
            .flat_map(|motion| {
                [i32::from(motion.cell.x), i32::from(motion.cell.y), motion.what as i32]
            })
            .collect()
    }

    // What to show

    #[func]
    fn is_day(&self) -> bool {
        self.world().time == Time::Day
    }

    /// Ticks since the airport opened this morning.
    #[func]
    fn now(&self) -> i64 {
        i64::from(self.world().flights.now)
    }

    #[func]
    fn money(&self) -> i64 {
        i64::from(self.world().books.money)
    }

    #[func]
    fn can_undo(&self) -> bool {
        self.world().can_undo()
    }

    #[func]
    fn can_redo(&self) -> bool {
        self.world().can_redo()
    }

    /// Bags that wait upstairs, per check-in hall.
    #[func]
    fn queues(&self) -> PackedInt32Array {
        self.world().queues.iter().map(|queue| queue.len() as i32).collect()
    }

    #[func]
    fn bag_count(&self) -> i64 {
        self.world().bags.len() as i64
    }

    /// Money, stamps, parts, contracts, offers, the last report: see `sim::campaign::Books`.
    #[func]
    fn books(&self) -> VarDictionary {
        to_dictionary(&self.world().books)
    }

    #[func]
    fn unlock_choices(&self) -> PackedInt32Array {
        let world = self.world();
        let choices = world.books.choices(&world.content, world.seed);
        choices.into_iter().map(|group| group as i32).collect()
    }

    /// Flights of the day, sorted by the time their chutes open.
    #[func]
    fn flights(&self) -> Array<Variant> {
        let flights = &self.world().flights;
        let mut views: Vec<FlightView> = flights
            .active()
            .map(|(id, flight)| FlightView {
                id,
                stand: flight.stand,
                phase: flights.phase(id),
                open: flight.open,
                close: flight.close,
                planned: flight.arrivals.len() as u32,
                checked_in: flight.next as u32,
                loaded: flight.loaded,
                lost: flight.lost,
            })
            .collect();
        views.sort_by_key(|view| (view.open, view.id));
        views.iter().map(to_variant).collect()
    }

    /// What the board announces for the day, empty on a quiet one: see `sim::trouble::Trouble`.
    #[func]
    fn trouble(&self) -> VarDictionary {
        self.world().trouble.as_ref().map(to_dictionary).unwrap_or_default()
    }

    /// Whether the trouble of today is behind us, see `World::is_trouble_over`.
    #[func]
    fn is_trouble_over(&self) -> bool {
        self.world().is_trouble_over()
    }

    /// The belt whose motor smokes or stands still, empty when all are fine.
    #[func]
    fn failing(&self) -> VarDictionary {
        self.world().failing.as_ref().map(to_dictionary).unwrap_or_default()
    }

    /// Diverters and sorter exits with their rules, for the signs above them.
    #[func]
    fn signs(&self) -> Array<Variant> {
        let parts = self.world().layout.iter().map(|(_, part)| &part.spec);
        parts.filter(|spec| spec.kind.has_rule()).map(to_variant).collect()
    }

    /// The part on a cell, empty when there is none.
    #[func]
    fn part_at(&self, cell: Vector2i) -> VarDictionary {
        let world = self.world();
        let Some(id) = world.layout.at(planning::cell(cell)) else { return VarDictionary::new() };
        let spec = world.layout.part(id).spec.clone();
        let cost = world.content.part(spec.kind).cost;
        let ports = spec.entries().into_iter();
        let entries = ports.filter(|port| world.layout.feeder(*port).is_some()).count();
        to_dictionary(&PartView { id, spec, cost, entries })
    }

    /// Per cell, the upper floor after the lower one: 0 solid, 1 for sale, 2 usable.
    #[func]
    fn ground(&self) -> PackedByteArray {
        self.world().layout.ground_codes().into()
    }

    /// Per cell: 1 where a heated grate is in the floor.
    #[func]
    fn warm_ground(&self) -> PackedByteArray {
        self.world().layout.warm_codes().into()
    }

    /// Per cell of the upper floor: 0 nothing, 1 for sale, 2 usable, 3 a part goes through it.
    #[func]
    fn deck(&self) -> PackedByteArray {
        let layout = &self.world().layout;
        let below = layout.cell_count() / usize::from(layout.floors());
        let mut deck = layout.ground_codes();
        for (_, part) in layout.iter().filter(|(_, part)| part.spec.kind.joins_floors()) {
            for index in part.spec.cells().filter_map(|cell| layout.index(cell)) {
                deck[index] = 3;
            }
        }
        deck[below..].into()
    }

    /// Smallest rectangle around everything the player built.
    #[func]
    fn machine_area(&self) -> Rect2i {
        let (from, to) = self.world().layout.built_bounds();
        Rect2i::from_position_end(
            Vector2i::new(from.x.into(), from.y.into()),
            Vector2i::new(to.x.into(), to.y.into()),
        )
    }

    /// Per cell: 1 where the player may walk and build and nothing stands yet.
    #[func]
    fn free_ground(&self) -> PackedByteArray {
        let layout = &self.world().layout;
        let mut free = layout.ground_codes();
        free.iter_mut().for_each(|code| *code = u8::from(*code == 2));
        for (_, part) in layout.iter() {
            for index in part.spec.cells().filter_map(|cell| layout.index(cell)) {
                free[index] = 0;
            }
        }
        free.into()
    }

    /// Bags below that cannot reach their plane any more.
    #[func]
    fn late_count(&self) -> i64 {
        let world = self.world();
        world.bags.ids().filter(|id| world.flights.is_late(world.bags.get(*id).flight)).count()
            as i64
    }

    /// Per parcel of land: 1 when it belongs to the player.
    #[func]
    fn owned_parcels(&self) -> PackedByteArray {
        self.world().layout.owned_parcels().iter().map(|owned| u8::from(*owned)).collect()
    }

    #[func]
    fn heat(&self) -> PackedInt32Array {
        self.world().heat.cells.iter().map(|samples| *samples as i32).collect()
    }

    /// Parts that cannot work: x, y and the reason (`sim::advice::Advice`) for each.
    #[func]
    fn advice(&self) -> PackedInt32Array {
        advice::advice(self.world())
            .into_iter()
            .flat_map(|(cell, advice)| [i32::from(cell.x), i32::from(cell.y), advice as i32])
            .collect()
    }

    // Drawing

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
        let end = window.end();
        let window = Window { from: (window.position.x, window.position.y), to: (end.x, end.y) };
        let world = self.world.as_ref().expect("call begin or resume first");
        self.snapshot.build(world, &self.look, window);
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

    /// The bags of a kind in the last snapshot and free room behind them, see `sim::batch`.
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
}

fn name_of(value: &impl serde::Serialize) -> GString {
    to_variant(value).try_to().unwrap_or_default()
}

fn code(result: Result<(), sim::CommandError>) -> GString {
    match result {
        Ok(()) => GString::new(),
        Err(error) => GString::from(error.code()),
    }
}
