//! The airport: one value that holds everything, moved by commands and by ticks.

use std::collections::VecDeque;
use std::sync::Arc;

use serde::{Deserialize, Serialize};

use crate::bag::{Bag, BagId, Bags, Harm, Nature, Screening};
use crate::campaign::Books;
use crate::cause::{Gone, Holdups, Knowledge};
use crate::command::{Command, CommandError};
use crate::content::Content;
use crate::event::{Event, Loss, Motion, MotionKind};
use crate::flight::{Flights, GROUND_TICKS, Phase};
use crate::flow::Flow;
use crate::fuse::Fuse;
use crate::heat::{Heat, SAMPLE_TICKS};
use crate::history::{Direction, History};
use crate::layout::Layout;
use crate::line::{LineId, NO_LINE};
use crate::network::{Loose, Network};
use crate::node::PATIENCE_TICKS;
use crate::part::{Config, OUT_FRONT, PartId, PartKind, PartSpec};
use crate::replay::Logged;
use crate::report::Report;
use crate::trouble::{Failing, Trouble};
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
    pub content: Arc<Content>,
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
    /// Of the day on the board, known since the night before.
    pub trouble: Option<Trouble>,
    /// Only matters where the building has little power.
    pub fuse: Fuse,
    /// What the airlines of the day wish for, and how far that is.
    pub wishes: Wishes,
    /// The belt whose motor smokes or stands still.
    pub failing: Option<Failing>,
    pub(crate) history: History,
    /// Every order since the last morning.
    pub(crate) log: Vec<Logged>,
    sources: Vec<PartId>,
    pub(crate) events: Vec<Event>,
    /// What is wrong with the plan, until it changes.
    pub(crate) knowledge: Option<Knowledge>,
    /// See [`Flow::gone`] and [`Flow::refused`].
    pub(crate) gone: Vec<Gone>,
    pub(crate) refused: Vec<(BagId, LineId, u32)>,
    motions: Vec<Motion>,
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
            trouble: None,
            fuse: Fuse::default(),
            wishes: Wishes::default(),
            failing: None,
            history: History::default(),
            log: Vec::new(),
            sources,
            events: Vec::new(),
            knowledge: None,
            gone: Vec::new(),
            refused: Vec::new(),
            motions: Vec::new(),
            layout,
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

    /// Bags that lost their belt start again at their check-in hall, first in the queue.
    pub(crate) fn send_back(&mut self, mut bags: Vec<BagId>) {
        bags.sort_unstable_by_key(|id| std::cmp::Reverse(self.bags.get(*id).serial));
        for id in bags {
            let source = self.bags.get(id).source as usize;
            self.queues[source].push_front(id);
        }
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
            Command::Unlock { group } => {
                self.books.clone().unlock(&self.content, self.seed, *group)
            }
            Command::BuyParcel { parcel } => {
                let info = self.content.airport.parcels.get(*parcel);
                let info = info.ok_or(CommandError::NothingThere)?;
                if self.layout.owns_parcel(*parcel) {
                    return Err(CommandError::NothingThere);
                }
                if info.cost > self.books.money {
                    return Err(CommandError::TooExpensive);
                }
                Ok(())
            }
            Command::Build { work } => self.check_work(work),
            Command::Paint { livery } => self.check_paint(*livery),
            Command::Pack { gift } => self.check_pack(*gift),
            Command::Take { gift } => self.check_gift(*gift),
            Command::AskForHelp => {
                night_only(night)?;
                self.books.check_help(&self.content)
            }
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
            Command::SignContract { contract } => {
                if self.books.sign(contract).is_ok() {
                    self.schedule(contract);
                    self.deal_gates();
                    self.events.push(Event::ContractSigned { contract: contract.clone() });
                }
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
            Command::Paint { livery } => self.books.livery = *livery,
            Command::Pack { gift } => self.pack(*gift),
            Command::Take { gift } => self.take_gift(*gift),
            Command::AskForHelp => self.books.take_help(&self.content),
            Command::StayOpen => self.books.endless = true,
            Command::OpenDay => self.begin_day(),
        }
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
        self.watch_trouble();
        self.check_in();
        let stopped = self.stopped_line();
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
            stopped,
            wishes: &mut self.wishes,
        };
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
        for event in &self.events[first_new..] {
            self.books.digest(&self.content, event);
        }
        self.clock += 1;
        self.flights.now += 1;
        if self.is_day_over() {
            self.close_day();
        }
    }

    /// Bags that left without their plane, each with its reason.
    pub(crate) fn report_gone(&mut self) {
        for gone in std::mem::take(&mut self.gone) {
            let why = self.judge_loss(&gone);
            self.wishes.lose(&gone.bag, &self.flights);
            let Gone { bag, reason, cell } = gone;
            self.events.push(Event::Lost { flight: bag.flight, reason, cell, why });
        }
    }

    fn announce(&mut self) {
        let now = self.flights.now;
        // From now on it is the only gate of that flight that counts.
        if self.flights.active().any(|(_, flight)| flight.announced > 0 && now == flight.announced)
        {
            self.knowledge = None;
        }
        for (id, flight) in self.flights.active() {
            let stand = flight.stand;
            if flight.announced > 0 && now == flight.announced {
                self.events.push(Event::GateCalled { flight: id, stand });
            }
            if now == flight.open.saturating_sub(GROUND_TICKS) {
                self.events.push(Event::PlaneArrived { flight: id, stand });
            }
            if now == flight.open {
                self.events.push(Event::ChuteOpened { flight: id, stand });
            }
            if now == flight.close {
                self.events.push(Event::ChuteClosed {
                    flight: id,
                    stand,
                    loaded: flight.loaded,
                    planned: flight.arrivals.len() as u32,
                });
            }
            if now == flight.close + GROUND_TICKS {
                self.events.push(Event::PlaneLeft { flight: id, stand });
            }
        }
    }

    /// New bags join the queue of their hall, and each hall sends one down when it has room.
    fn check_in(&mut self) {
        let now = self.flights.now;
        for id in 0..self.flights.list.len() {
            let flight = &mut self.flights.list[id];
            while flight.active
                && let Some(arrival) = flight.arrivals.get(flight.next)
                && arrival.tick <= now
            {
                let length = self.content.bag(arrival.kind).length;
                let source = arrival.source;
                let is_transfer = self.content.airport.sources[usize::from(source)].hatch;
                let bag = Bag {
                    priority: arrival.priority,
                    flagged: arrival.flagged,
                    team: arrival.team,
                    born: now,
                    screening: if is_transfer { Screening::Cleared } else { Screening::Unscreened },
                    trace: self.wishes.trace(id as u8),
                    ..Bag::new(arrival.kind, id as u8, source, length)
                };
                flight.next += 1;
                self.queues[usize::from(source)].push_back(self.bags.check_in(bag));
            }
        }
        let mut came_down = Vec::new();
        for (source, queue) in self.queues.iter_mut().enumerate() {
            let part = self.layout.part(self.sources[source]);
            let id = part.lines[OUT_FRONT];
            let Some(first) = queue.front().copied().filter(|_| id != NO_LINE) else { continue };
            let line = self.network.line_mut(id);
            if line.tail() >= 0 {
                queue.pop_front();
                let bag = self.bags.get(first);
                let nature = self.content.bag(bag.kind).nature;
                line.push(first, bag.length, 0, nature);
                came_down.push((first, id));
                self.heat.count(&self.layout, line);
                let cell = part.spec.cell;
                self.motions.push(Motion { cell, what: MotionKind::CheckedIn });
                let can_go_wrong = self.books.can_go_wrong(&self.content, nature);
                if can_go_wrong && self.books.today.special.insert(bag.kind) {
                    self.events.push(Event::SpecialBag { bag: bag.kind, cell });
                }
            }
        }
        came_down.into_iter().for_each(|(bag, line)| self.saw_line(bag, line));
    }

    /// Animals that stand where the floor is cold lose their patience. Every line is looked at
    /// once in [`SAMPLE_TICKS`], like for the heat map.
    fn watch_animals(&mut self) {
        let first = self.clock as usize % SAMPLE_TICKS;
        for id in self.network.order.iter().skip(first).step_by(SAMPLE_TICKS) {
            let line = self.network.line(*id);
            if line.animals == 0 {
                continue;
            }
            for (item, front) in line.fronts().take(line.standing) {
                let cell = line.lane_at(front - 1).cell;
                if item.nature != Nature::Alive || self.layout.is_warm(cell) {
                    continue;
                }
                let bag = self.bags.get_mut(item.bag);
                bag.cold += SAMPLE_TICKS as u32;
                if bag.cold >= PATIENCE_TICKS && bag.harm.is_none() {
                    let at = self.flights.now;
                    bag.harm = Some(Harm { reason: Loss::Upset, cell, at });
                    let (flight, reason) = (bag.flight, Loss::Upset);
                    self.events.push(Event::Harmed { flight, reason, cell });
                    self.motions.push(Motion { cell, what: MotionKind::Harmed });
                }
            }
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

    /// Line that starts at a check-in opening.
    pub fn source_line(&self, source: usize) -> LineId {
        self.layout.part(self.sources[source]).lines[OUT_FRONT]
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
    let mut spec = PartSpec::new(kind, opening.cell, opening.dir);
    spec.config = Config::Fixed(id as u8);
    spec
}
