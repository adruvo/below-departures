//! The airport: one value that holds everything, moved by commands and by ticks.

use std::collections::VecDeque;
use std::sync::Arc;

use serde::{Deserialize, Serialize};

use crate::bag::{BagId, Bags};
use crate::books::Books;
use crate::cause::{Ease, Gone, Holdups, Knowledge};
use crate::command::{Command, CommandError};
use crate::content::Content;
use crate::evening::night::Eve;
use crate::event::{Event, Motion};
use crate::flight::{Flights, Phase};
use crate::flow::Flow;
use crate::fuse::Fuse;
use crate::heat::Heat;
use crate::history::{Direction, History};
use crate::incident::{Active, Effect, End, Incident};
use crate::keepsake;
use crate::layout::Layout;
use crate::line::LineId;
use crate::network::{Loose, Network};
use crate::part::{Config, PartId, PartKind, PartSpec};
use crate::preview::Passers;
use crate::replay::Logged;
use crate::report::{Report, Ribbon};
use crate::save::Settled;
use crate::wish::Wishes;

#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Time {
    /// Closed: time stands still, contracts are signed, the machine is empty.
    Night,
    Day,
}

#[derive(Clone, Debug)]
pub struct World {
    /// The airport as it is today.
    pub content: Arc<Content>,
    /// As it was read. A calendar changes `content` from one evening to the next.
    pub(crate) base: Arc<Content>,
    pub seed: u64,
    /// Ticks since the run started. The tick of the day is `flights.now`.
    pub clock: u32,
    pub time: Time,
    pub layout: Layout,
    pub network: Network,
    pub bags: Bags,
    pub flights: Flights,
    /// Bags that wait upstairs because the first belt is full, per check-in hall.
    pub queues: Vec<VecDeque<BagId>>,
    pub(crate) holdups: Holdups,
    pub books: Books,
    pub heat: Heat,
    pub(crate) passers: Passers,
    /// What happens on the day on the board, and what it does to it. See [`crate::incident`].
    pub incidents: Vec<Incident>,
    pub effects: Vec<Active>,
    /// Only matters where the building has little power.
    pub fuse: Fuse,
    /// What the airlines of the day wish for, and how far that is.
    pub wishes: Wishes,
    pub(crate) history: History,
    /// Every order since the last morning.
    pub(crate) log: Vec<Logged>,
    /// The evening before the day that runs or has just ended. Not saved.
    pub(crate) morning: Option<Arc<World>>,
    pub(crate) ease: Ease,
    /// What came back when it was loaded into a game that has changed.
    pub settled: Option<Settled>,
    /// The evening of whoever is visited. A guest hands the same code on.
    pub(crate) visited: Option<Eve>,
    pub(crate) sources: Vec<PartId>,
    pub(crate) events: Vec<Event>,
    /// What is wrong with the plan, until it changes.
    pub(crate) knowledge: Option<Knowledge>,
    /// See [`Flow::gone`] and [`Flow::refused`].
    pub(crate) gone: Vec<Gone>,
    pub(crate) refused: Vec<(BagId, LineId, u32)>,
    pub(crate) motions: Vec<Motion>,
}

impl World {
    pub fn new(content: Arc<Content>, seed: u64) -> Self {
        let mut world = Self::bare(content, seed);
        for spec in world.content.airport.built.clone() {
            world.layout.place(spec);
        }
        world.assemble_all();
        world.prepare_day();
        world
    }

    /// The building without any belts and without a plan for the day.
    pub(crate) fn bare(content: Arc<Content>, seed: u64) -> Self {
        let mut layout = Layout::new(&content.airport);
        let mut sources = Vec::new();
        let airport = &content.airport;
        for (id, opening) in airport.sources.iter().enumerate() {
            let kind = if opening.hatch { PartKind::Hatch } else { PartKind::Source };
            sources.push(layout.place(fixed(kind, opening, id)));
        }
        for (id, opening) in airport.stands.iter().enumerate() {
            layout.place(fixed(PartKind::Chute, opening, id));
        }
        Self {
            seed,
            clock: 0,
            time: Time::Night,
            network: Network::default(),
            bags: Bags::default(),
            flights: Flights::new(&content),
            queues: vec![VecDeque::new(); airport.sources.len()],
            holdups: Holdups::default(),
            books: Books::new(&content),
            heat: Heat::new(&layout),
            passers: Passers::default(),
            incidents: Vec::new(),
            effects: Vec::new(),
            fuse: Fuse::default(),
            wishes: Wishes::default(),
            history: History::default(),
            log: Vec::new(),
            morning: None,
            ease: Ease::default(),
            settled: None,
            visited: None,
            sources,
            events: Vec::new(),
            knowledge: None,
            gone: Vec::new(),
            refused: Vec::new(),
            motions: Vec::new(),
            layout,
            base: Arc::clone(&content),
            content,
        }
    }

    /// Builds the whole network from the plan. Bags on belts keep their places.
    pub fn assemble_all(&mut self) {
        let parts: Vec<PartId> = self.layout.iter().map(|(id, _)| id).collect();
        let mut loose = Loose::default();
        self.network.dissolve(&mut self.layout, &parts, &mut loose);
        let homeless = self.network.assemble(&mut self.layout, &self.bags, &self.content, loose);
        self.send_back(homeless);
    }

    /// Applies a command, or says why not and changes nothing.
    pub fn apply(&mut self, command: Command) -> Result<(), CommandError> {
        self.check(&command)?;
        self.perform(&command);
        self.log.push(Logged { clock: self.clock, command });
        Ok(())
    }

    /// Whether a command would work right now.
    pub fn check(&self, command: &Command) -> Result<(), CommandError> {
        self.check_rules(command.kind())?;
        let night_only = |ok: bool| if ok { Ok(()) } else { Err(CommandError::NotNow) };
        let night = self.time == Time::Night;
        match command {
            Command::Edit { remove, place } => self.check_edit(remove, place).map(|_| ()),
            Command::Configure { cell, config } => self.check_config(*cell, config),
            Command::MoveFlight { flight, stand } => self.check_move(*flight, *stand),
            Command::SignContract { contract } => {
                night_only(night)?;
                self.books.clone().sign(contract)
            }
            Command::SignFor { contract, person } => {
                night_only(night)?;
                self.books.clone().sign(contract)?;
                self.check_person(contract, person)
            }
            Command::Refuse { contract } => {
                night_only(night)?;
                let is_asked = self.books.diary.is_some() && self.books.offers.contains(contract);
                if is_asked { Ok(()) } else { Err(CommandError::NotOffered) }
            }
            Command::HearNews => self.check_news(),
            Command::GiveBack { keepsake } => self.check_give_back(keepsake),
            Command::Unlock { group } => {
                self.books.clone().unlock(&self.content, self.seed, *group)
            }
            Command::BuyParcel { parcel } => self.check_parcel(*parcel),
            Command::Build { work } => self.check_work(work),
            Command::SaveFor { work } => self.check_saving(work.as_deref()),
            Command::Shift { people } => self.check_shift(people),
            Command::Paint { livery } => self.check_paint(*livery),
            Command::Upstairs { stalls } => self.check_upstairs(stalls),
            Command::Pack { gift } => self.check_pack(*gift),
            Command::Take { gift } => self.check_gift(*gift),
            Command::AskForHelp => {
                night_only(night)?;
                self.books.check_help(&self.content)
            }
            Command::Decide { incident, choice, on } => self.check_decision(incident, choice, *on),
            Command::Remember { .. } => self.check_memory(),
            Command::StayOpen => self.check_stay(),
            Command::OpenDay => night_only(night),
            Command::Undo | Command::Redo => {
                let direction = direction_of(command);
                let step = self.history.peek(direction).ok_or(CommandError::NothingToUndo)?;
                self.check(step)
            }
        }
    }

    fn perform(&mut self, command: &Command) {
        self.knowledge = None;
        match command {
            Command::Edit { .. } | Command::Configure { .. } | Command::MoveFlight { .. } => {
                self.change_plan(command, Direction::Forward);
            }
            Command::Undo | Command::Redo => {
                let direction = direction_of(command);
                if let Some(step) = self.history.peek(direction).cloned() {
                    self.change_plan(&step, direction);
                }
            }
            Command::SignContract { contract } => self.sign(contract, None),
            Command::SignFor { contract, person } => self.sign(contract, Some(person)),
            Command::Refuse { contract } => self.refuse(contract),
            Command::HearNews => self.hear_news(),
            Command::GiveBack { keepsake } => {
                self.books.memory.flags.insert(keepsake::returned(keepsake));
            }
            Command::Unlock { group } => {
                // Checked before; an error here would only mean the stamp was not spent.
                let _ = self.books.unlock(&self.content, self.seed, *group);
            }
            Command::BuyParcel { parcel } => {
                self.books.money -= self.content.airport.parcels[*parcel].cost;
                self.layout.own_parcel(*parcel);
            }
            Command::Build { work } => self.build_work(work),
            Command::SaveFor { work } => self.books.saving.clone_from(work),
            Command::Shift { people } => self.books.shift = Some(people.clone()),
            Command::Paint { livery } => self.books.livery = *livery,
            Command::Upstairs { .. } => self.change_plan(command, Direction::Forward),
            Command::Pack { gift } => self.pack(*gift),
            Command::Take { gift } => self.take_gift(*gift),
            Command::AskForHelp => self.books.take_help(&self.content),
            Command::Decide { incident, choice, on } => self.decide(incident, choice, *on),
            Command::Remember { memory } => self.remember(memory),
            Command::StayOpen => self.books.endless.is_on = true,
            Command::OpenDay => self.begin_day(),
        }
        let layout = &self.layout;
        let has_rule = |cell| layout.part_at(cell).is_some_and(|part| part.spec.kind.has_rule());
        self.passers.keep(has_rule);
    }

    pub(crate) fn check_move(&self, flight: u8, stand: u8) -> Result<(), CommandError> {
        let known = (flight as usize) < self.flights.list.len()
            && (stand as usize) < self.content.airport.stands.len();
        if !known {
            return Err(CommandError::NothingThere);
        }
        if !matches!(self.flights.phase(flight), Phase::Off | Phase::Expected) {
            return Err(CommandError::NotNow);
        }
        if self.is_gate_fixed(flight) || self.flights.get(flight).announced > 0 {
            return Err(CommandError::GateFixed);
        }
        if self.content.airport.stands[usize::from(stand)].reclaim
            != self.content.comes_home(flight)
        {
            return Err(CommandError::WrongDoor);
        }
        if !self.is_stand_built(stand) {
            return Err(CommandError::NothingThere);
        }
        if !self.is_reachable(stand) {
            return Err(CommandError::NoGround);
        }
        if self.flights.fits(flight, stand) { Ok(()) } else { Err(CommandError::StandTaken) }
    }

    /// One tick. Does nothing at night.
    pub fn step(&mut self) {
        if self.time == Time::Night {
            return;
        }
        let first_new = self.events.len();
        self.announce();
        self.keep_mistakes();
        self.watch_incidents();
        self.check_in();
        let stopped = self.stopped_lines();
        let closed = self.closed_carts();
        let rebooks = self.rebooks();
        let (brought, rushed) = (self.hand_over(), self.rushed_lines());
        let before = self.books.today.energy;
        let mut flow = Flow {
            network: &mut self.network,
            layout: &mut self.layout,
            bags: &mut self.bags,
            flights: &mut self.flights,
            content: &self.content,
            events: &mut self.events,
            gone: &mut self.gone,
            refused: &mut self.refused,
            motions: &mut self.motions,
            clock: self.clock,
            energy: &mut self.books.today.energy,
            heat: &mut self.heat,
            passers: &mut self.passers,
            ease: self.ease,
            stopped,
            closed,
            rushed,
            wishes: &mut self.wishes,
            rebooks,
        };
        flow.hand_in(brought);
        if !self.fuse.is_dark() {
            flow.step();
        }
        let draw = (self.books.today.energy - before) as u32;
        self.watch_fuse(draw);
        self.heat.sample(&self.layout, &self.network, self.clock);
        self.watch_waits();
        self.watch_wishes(draw);
        self.report_gone();
        if self.content.airport.cold {
            self.watch_animals();
        }
        self.digest_events(first_new);
        self.clock += 1;
        self.flights.now += 1;
        if self.is_day_over() {
            self.close_day();
        }
    }

    /// What happened goes into the books, from the event at this place on.
    pub(crate) fn digest_events(&mut self, first_new: usize) {
        for event in &self.events[first_new..] {
            self.books.digest(&self.content, event, self.flights.now);
            let Event::Marked { flight, end, .. } = *event else { continue };
            let brought = |active: &&Active| matches!(active.effect, Effect::Bring { flight: theirs, .. } if theirs == flight);
            if let Some(active) = self.effects.iter().find(brought) {
                self.books.memory.flags.insert(end.flag(&active.by));
                self.books.today.ribbons.push(Ribbon { by: active.by.clone(), end });
            }
        }
    }

    /// Bags that left without their plane, each with its reason.
    pub(crate) fn report_gone(&mut self) {
        for gone in std::mem::take(&mut self.gone) {
            let why = self.judge_loss(&gone);
            self.wishes.lose(&gone.bag, &self.flights);
            let Gone { bag, reason, cell } = gone;
            if bag.marked {
                self.events.push(Event::Marked { flight: bag.flight, end: End::Missed, cell });
            }
            self.events.push(Event::Lost { flight: bag.flight, reason, cell, why });
        }
    }

    /// Cells covered by the player's parts.
    pub fn tiles(&self) -> u32 {
        self.layout
            .iter()
            .filter(|(_, part)| !part.spec.kind.is_fixed())
            .map(|(_, part)| part.spec.cells().count() as u32)
            .sum()
    }

    pub fn report(&self) -> Option<&Report> {
        self.books.report.as_ref()
    }

    pub fn can_undo(&self) -> bool {
        self.history.can(Direction::Undo)
    }

    pub fn can_redo(&self) -> bool {
        self.history.can(Direction::Redo)
    }

    pub fn drain_events(&mut self) -> Vec<Event> {
        std::mem::take(&mut self.events)
    }

    pub fn drain_motions(&mut self) -> Vec<Motion> {
        std::mem::take(&mut self.motions)
    }
}

fn direction_of(command: &Command) -> Direction {
    match command {
        Command::Undo => Direction::Undo,
        Command::Redo => Direction::Redo,
        _ => Direction::Forward,
    }
}

fn fixed(kind: PartKind, opening: &crate::content::Opening, id: usize) -> PartSpec {
    PartSpec { config: Config::Fixed(id as u8), ..PartSpec::new(kind, opening.cell, opening.dir) }
}
