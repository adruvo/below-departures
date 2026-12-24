//! The Godot side of the simulation. Every method translates its arguments, calls `sim` and
//! translates the result. A rule that turns up in here is in the wrong crate.

mod building;
mod convert;
mod drawing;
mod guard;
mod jury;
mod planning;
mod scribe;
mod sharing;

use std::sync::Arc;

use godot::prelude::*;
use sim::Command;
use sim::bag::BagKind;
use sim::campaign::Books;
use sim::content::Content;
use sim::flight::Phase;
use sim::models::Group;
use sim::part::{PartId, PartKind, PartSpec};
use sim::rates::{self, PartUse};
use sim::snapshot::{Look, Snapshot};
use sim::world::{Time, World};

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
    /// Why nothing moves any more, see `guard`.
    failure: Option<String>,
}

#[derive(serde::Serialize)]
struct FlightView {
    id: u8,
    stand: u8,
    /// Opening its bags come from.
    hall: u8,
    /// Whether the gate is on the board. Else `stand` is only what the player planned.
    is_known: bool,
    /// Gates it may leave from while nobody knows which one it will be.
    maybe: Vec<u8>,
    /// Its bags come from planes that have just landed.
    is_transfer: bool,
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
    #[serde(flatten)]
    work: PartUse,
}

impl SimWorld {
    fn world(&self) -> &World {
        self.world.as_ref().expect("call begin or resume first")
    }

    fn is_transfer(&self, source: u8) -> bool {
        self.world().content.airport.sources[usize::from(source)].hatch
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

    /// The airport as the rules know it: the content file with numbers for names, see
    /// `sim::content::Names`. After `plan_daily` the one of that day.
    #[func]
    fn map(&self) -> VarDictionary {
        to_dictionary(&self.content.as_ref().expect("call read_content first").airport)
    }

    /// What came back when a save was opened that was made with other content: `parts`, `money`,
    /// `stamps`, `day_again`. Empty when nothing had to be settled.
    #[func]
    fn settled(&self) -> VarDictionary {
        self.world().settled.as_ref().map(to_dictionary).unwrap_or_default()
    }

    #[func]
    fn begin(&mut self, seed: i64) {
        let content = self.content.clone().expect("call read_content first");
        self.world = Some(World::new(content, seed as u64));
        self.failure = None;
        self.snapshot.cut();
    }

    /// Continues a saved game. Returns what is wrong with the save, see `sim::save::LoadError`,
    /// or "".
    #[func]
    fn resume(&mut self, save: GString) -> GString {
        let content = self.content.clone().expect("call read_content first");
        match World::from_json(content, &save.to_string()) {
            Ok(world) => {
                self.world = Some(world);
                self.failure = None;
                self.snapshot.cut();
                GString::new()
            }
            Err(error) => GString::from(error.to_string().as_str()),
        }
    }

    #[func]
    fn save_text(&self) -> GString {
        GString::from(self.world().to_json().as_str())
    }

    // Play

    /// Applies a command. Returns the reason when it is refused, or "".
    #[func]
    fn apply(&mut self, command: VarDictionary) -> GString {
        match from_variant::<Command>(&command.to_variant()) {
            Ok(command) => match self.guarded(|world| world.apply(command)) {
                Some(answer) => code(answer),
                None => GString::from("broken"),
            },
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
        self.guarded(|world| (0..count).for_each(|_| world.step()));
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
                hall: flight.source,
                is_known: flights.known_gate(id).is_some(),
                maybe: self.world().maybe_gates(id),
                is_transfer: self.is_transfer(flight.source),
                phase: flights.phase(id),
                open: flight.open,
                close: flight.close,
                planned: flight.arrivals.len() as u32,
                checked_in: flight.next as u32,
                loaded: flight.loaded,
                lost: flight.lost,
            })
            .collect();
        views.sort_by_key(|view| (view.close, view.id));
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
        let work = world.use_of(spec.cell);
        to_dictionary(&PartView { id, spec, cost, entries, work })
    }

    /// Bags a minute that a part takes, -1 when it never holds anybody up.
    #[func]
    fn rate_of(&self, kind: i64) -> i64 {
        let kind = PartKind::ALL[kind as usize];
        rates::of(&self.world().content, kind).map_or(-1, i64::from)
    }

    /// Bags and the busiest minute of the coming day, per opening and per gate: see
    /// `sim::rates::Forecast`.
    #[func]
    fn forecast(&self) -> VarDictionary {
        to_dictionary(&self.world().forecast())
    }

    /// What the town pays when the till is empty, 0 while nobody needs to ask.
    #[func]
    fn help_offered(&self) -> i64 {
        let world = self.world();
        let is_offered = world.check(&Command::AskForHelp).is_ok();
        if is_offered { i64::from(Books::help(&world.content)) } else { 0 }
    }

    #[func]
    fn heat(&self) -> PackedInt32Array {
        self.world().heat.cells.iter().map(|samples| *samples as i32).collect()
    }

    /// Mistakes in the plan, one per cell: see `sim::cause::Fault`.
    #[func]
    fn faults(&mut self) -> Array<Variant> {
        self.world_mut().faults().iter().map(to_variant).collect()
    }

    /// Only where they are, x and y in turn, for the marks that look again all day.
    #[func]
    fn fault_cells(&mut self) -> PackedInt32Array {
        let faults = self.world_mut().faults();
        faults.iter().flat_map(|fault| [fault.cell.x.into(), fault.cell.y.into()]).collect()
    }

    /// Bags on loops that ride on although their plane has left.
    #[func]
    fn missed_riders(&self) -> i64 {
        self.world().missed_riders() as i64
    }

    /// Why bags missed their plane today, those still below too, the dearest cause first: see
    /// `sim::cause::Damage`.
    #[func]
    fn damages(&mut self) -> Array<Variant> {
        self.world_mut().damages_so_far().iter().map(to_variant).collect()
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
