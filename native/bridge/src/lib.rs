//! The Godot side of the simulation. Every method translates its arguments, calls `sim` and
//! translates the result. A rule that turns up in here is in the wrong crate.

mod adviser;
mod board;
#[cfg(feature = "tools")]
mod bot;
mod building;
mod convert;
mod drawing;
mod evenings;
mod guard;
mod jury;
mod model_room;
mod planning;
mod scribe;
mod sharing;
mod shift;

use std::sync::Arc;

use godot::prelude::*;
use picture::models::Group;
use picture::snapshot::{Look, Snapshot};
use sim::Command;
use sim::bag::BagKind;
use sim::books::Books;
use sim::cause::Fault;
use sim::command::OrderKind;
use sim::content::Content;
use sim::part::{PartId, PartKind, PartSpec};
use sim::rates::{self, PartUse};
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

    fn world_mut(&mut self) -> &mut World {
        self.world.as_mut().expect("call begin or resume first")
    }
}

#[godot_api]
impl SimWorld {
    #[func]
    fn version() -> GString {
        GString::from(sim::version().as_str())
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

    /// Reads everything about an airport. `text` is asked for one file of `content/` after the other.
    /// Returns what is wrong with them, or "".
    #[func]
    fn read_content(&mut self, airport: GString, text: Callable) -> GString {
        let text = |path: &str| {
            let text = text.call(&[GString::from(path).to_variant()]);
            text.try_to::<GString>().unwrap_or_default().to_string()
        };
        match Content::read(&airport.to_string(), text) {
            Ok(content) => {
                self.content = Some(Arc::new(content));
                GString::new()
            }
            Err(problem) => GString::from(problem.as_str()),
        }
    }

    /// The airport as the rules know it: the content file with numbers for names, see
    /// `sim::content::Names`. After `deal` or `visit` as it is played then, and in a career as it is
    /// tonight: a calendar changes hours, wishes and the floor.
    #[func]
    fn map(&self) -> VarDictionary {
        let tonight = self.world.as_ref().map(|world| &world.content).or(self.content.as_ref());
        to_dictionary(&tonight.expect("call read_content first").airport)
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
        self.world = Some(World::career(content, seed as u64));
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

    /// Every order since the last morning with its time, for a report: see `sim::replay::Replay`. Also of an
    /// airport that has broken down.
    #[func]
    fn orders_text(&self) -> GString {
        let orders = serde_json::to_string(&self.world().replay()).expect("orders are plain data");
        GString::from(orders.as_str())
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

    /// Whether there is such an order at all in the way this airport is played, by its word in `do`.
    #[func]
    fn has_order(&self, word: GString) -> bool {
        let content = self.content.as_ref().expect("call read_content first");
        let order = from_variant::<OrderKind>(&word.to_variant());
        order.is_ok_and(|order| content.play.rules.orders.contains(&order))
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

    /// Money, stamps, contracts, offers, the last report: see `sim::books::Books`. `parts` has all that
    /// is for sale tonight, `settings` what parts can be told: see `sim::arrival::Setting`.
    #[func]
    fn books(&self) -> VarDictionary {
        let world = self.world();
        let mut books = to_dictionary(&world.books);
        books.set("parts", &to_variant(&world.parts_on_sale()));
        books.set("settings", &to_variant(&world.settings()));
        books
    }

    #[func]
    fn unlock_choices(&self) -> PackedInt32Array {
        let world = self.world();
        let choices = world.books.choices(&world.content, world.seed);
        choices.into_iter().map(|group| group as i32).collect()
    }

    /// Diverters and sorter exits with their rules and bars with what they hold for, and towers with an order, for
    /// the signs above them.
    #[func]
    fn signs(&self) -> Array<Variant> {
        let parts = self.world().layout.iter().map(|(_, part)| &part.spec);
        parts
            .filter(|spec| spec.kind.has_rule() || spec.until().is_some() || spec.has_order())
            .map(to_variant)
            .collect()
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

    /// Bags that a part keeps at once, 0 for parts that keep none.
    #[func]
    fn room_of(&self, kind: i64) -> i64 {
        let kind = PartKind::ALL[kind as usize];
        rates::room_in(&self.world().content, kind).map_or(0, i64::from)
    }

    /// What the day asks of a place, empty where nothing stands: see `sim::cause::Traffic`.
    #[func]
    fn traffic_at(&mut self, cell: Vector2i) -> VarDictionary {
        let traffic = self.world_mut().traffic_at(planning::cell(cell));
        traffic.map_or_else(VarDictionary::new, |traffic| to_dictionary(&traffic))
    }

    /// What the town pays when the till is empty, 0 while nobody needs to ask.
    #[func]
    fn help_offered(&self) -> i64 {
        let world = self.world();
        let is_offered = world.check(&Command::AskForHelp).is_ok();
        if is_offered { i64::from(Books::help(&world.content)) } else { 0 }
    }

    /// What the town gives for a stamp tonight, 0 when it takes none.
    #[func]
    fn stamp_price(&self) -> i64 {
        let world = self.world();
        let is_wanted = world.check(&Command::TradeStamp).is_ok();
        if is_wanted { i64::from(Books::stamp_price(&world.content)) } else { 0 }
    }

    #[func]
    fn heat(&self) -> PackedInt32Array {
        self.world().heat.cells.iter().map(|samples| *samples as i32).collect()
    }

    /// Mistakes in the plan, one per cell, and what they cost: see `sim::cause::Fault`. The dearest
    /// comes first.
    #[func]
    fn faults(&mut self) -> Array<Variant> {
        let world = self.world_mut();
        let mut faults: Vec<_> =
            world.faults().into_iter().map(|fault| (world.bags_of(&fault), fault)).collect();
        faults.sort_by_key(|((bags, _), _)| std::cmp::Reverse(*bags));
        let tell = |((bags, sealed), fault): &((u32, u32), Fault)| {
            let mut told = to_dictionary(fault);
            told.set("bags", i64::from(*bags));
            told.set("sealed", i64::from(*sealed));
            told.to_variant()
        };
        faults.iter().map(tell).collect()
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
