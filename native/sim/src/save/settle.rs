//! An airport that was saved with other content. Numbers get the places their names have today. What the
//! game has no more is paid back, what does not fit the floor any more as well, and the player is told.
//!
//! As long as every bag still has its place the day goes on. If not, it begins again: the machine
//! stands as far as it can, and no bag is lost that nobody can explain.

use std::sync::Arc;

use serde::Serialize;

use crate::cause::Holdups;
use crate::content::{Content, Names};
use crate::fuse::Fuse;
use crate::node::NodeState;
use crate::part::{Config, PartKind, PartSpec};
use crate::refs::{Ref, Refs};
use crate::report::Tally;
use crate::save::{LoadError, Save, SavedLine, SavedPart, by_number};
use crate::wish::Wishes;
use crate::world::{Time, World};

/// What came back for things that are gone.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq, Serialize)]
pub struct Settled {
    pub parts: u32,
    pub money: u32,
    pub stamps: u32,
    pub day_again: bool,
}

impl World {
    pub fn load(content: Arc<Content>, mut save: Save) -> Result<Self, LoadError> {
        if content.airport.id != save.airport {
            return Err(LoadError::WrongAirport);
        }
        if save.revision == content.revision() {
            return Self::build(content, save);
        }
        if content.play.rules.days.is_some() {
            return Err(LoadError::Outdated);
        }
        let is_whole = save.rename(&content);
        save.pay_back(&content);
        let as_it_was = Self::build(Arc::clone(&content), save.clone()).ok();
        // A flight that is new on the board has no gate, and nobody knows its bags of today.
        let knows_all = |world: &Self| {
            let mut active = world.flights.active();
            active.all(|(id, _)| save.flights.contains_key(&save.names.flights[usize::from(id)]))
        };
        let mut world = match as_it_was.filter(|world| is_whole && knows_all(world)) {
            Some(world) => world,
            None => Self::since_last_night(content, &mut save)?,
        };
        world.settled = Some(save.settled).filter(|settled| *settled != Settled::default());
        Ok(world)
    }

    /// Opens the airport at the beginning of the saved day, with every part that still can stand.
    fn since_last_night(content: Arc<Content>, save: &mut Save) -> Result<Self, LoadError> {
        let has_chosen = save.books.offers.is_empty();
        save.go_back_to_night();
        save.fit_parts(&content);
        // The day is planned anew, and only then every flight has a gate.
        let mut world = Self::build(content, save.clone())?;
        world.prepare_day();
        if has_chosen {
            world.books.offers.clear();
        }
        Ok(world)
    }
}

impl Save {
    /// Writes today's numbers. False when a bag has lost its flight or its hall.
    fn rename(&mut self, content: &Content) -> bool {
        let today = Names::of(&content.airport);
        let numbers = self.names.numbers_in(&today);
        let (bags, groups) = (self.bags.len(), self.books.groups.len());
        self.refs(&mut |one| numbers.give(one));
        let halls = today.halls.len();
        self.queues = by_number(std::mem::take(&mut self.queues), &numbers.halls, halls);
        self.holdups.move_halls(&numbers.halls, halls);
        self.flights.retain(|code, _| today.flights.contains(code));
        self.names = today;
        let stamps = (groups - self.books.groups.len()) as u32;
        self.settled.stamps += stamps;
        self.books.stamps = self.books.stamps.saturating_add(stamps);
        self.bags.len() == bags
    }

    /// Money for what the game has no more.
    fn pay_back(&mut self, content: &Content) {
        let mut money = 0_u32;
        let is_there = |id: &String| content.airport.parcels.iter().any(|land| land.id == *id);
        let mut keep = |is_there: bool, price: u32| {
            money = money.saturating_add(if is_there { 0 } else { price });
            is_there
        };
        self.land.retain(|id, price| keep(is_there(id), *price));
        self.works.retain(|id, price| keep(content.work(id).is_some(), *price));
        self.books.forget_unknown(content);
        self.books.parts = self.books.parts_for_sale(content);
        self.earn(money);
    }

    fn earn(&mut self, money: u32) {
        self.settled.money = self.settled.money.saturating_add(money);
        self.books.money = self.books.money.saturating_add(money);
    }

    /// Forgets the day that runs. What it earned so far stays in the till.
    fn go_back_to_night(&mut self) {
        self.settled.day_again = self.time == Time::Day;
        self.time = Time::Night;
        self.now = 0;
        self.bags.clear();
        self.lines.clear();
        self.trays.clear();
        self.queues.iter_mut().for_each(Vec::clear);
        self.holdups = Holdups::default();
        for flight in self.flights.values_mut() {
            (flight.next, flight.loaded, flight.lost, flight.travel) = (0, 0, 0, 0);
        }
        self.heat.clear();
        self.passes.clear();
        self.failing = None;
        self.fuse = Fuse::default();
        self.books.today = Tally::default();
        self.wishes = Wishes::default();
        self.log.clear();
    }

    /// Keeps the parts that can stand on the floor of today. The others are paid back at the price of
    /// today.
    fn fit_parts(&mut self, content: &Arc<Content>) {
        let mut hall = World::bare(Arc::clone(content), self.seed);
        hall.books = self.books.clone();
        hall.take_ground(&self.land);
        let parts = std::mem::take(&mut self.parts).into_iter().map(|part| part.spec);
        let (mut all, mut standing) = (Vec::new(), Vec::new());
        for mut spec in parts.filter(|spec| !spec.kind.is_fixed()) {
            all.push(spec.kind);
            if hall.check_ground(&spec).is_err()
                || spec.cells().any(|cell| hall.layout.at(cell).is_some())
            {
                continue;
            }
            if !hall.is_valid_config(&spec, &spec.config) {
                spec.config = Config::None;
            }
            hall.layout.place(spec.clone());
            standing.push(spec);
        }
        // Half a cart line is none.
        let has_other_end = |spec: &PartSpec| {
            let other = spec.partner().and_then(|cell| hall.layout.part_at(cell));
            other.is_some_and(|other| {
                other.spec.kind.is_station() && other.spec.partner() == Some(spec.cell)
            })
        };
        standing.retain(|spec| !spec.kind.is_station() || has_other_end(spec));
        let count = |kind: PartKind, parts: &mut dyn Iterator<Item = PartKind>| {
            parts.filter(|other| *other == kind).count()
        };
        let mut money = 0;
        for kind in PartKind::ALL {
            let before = count(kind, &mut all.iter().copied());
            let now = count(kind, &mut standing.iter().map(|spec| spec.kind));
            money += hall.worth(kind, before) - hall.worth(kind, now);
        }
        self.settled.parts += (all.len() - standing.len()) as u32;
        self.earn(u32::try_from(money).unwrap_or(u32::MAX));
        let part = |spec| SavedPart { spec, node: NodeState::default() };
        self.parts = standing.into_iter().map(part).collect();
    }
}

impl Refs for SavedPart {
    fn refs(&mut self, see: &mut impl FnMut(Ref) -> bool) -> bool {
        self.spec.refs(see)
    }
}

impl Refs for SavedLine {
    fn refs(&mut self, see: &mut impl FnMut(Ref) -> bool) -> bool {
        self.start.refs(see)
    }
}

impl Refs for Save {
    fn refs(&mut self, see: &mut impl FnMut(Ref) -> bool) -> bool {
        self.flights.retain(|_, flight| flight.refs(see));
        if self.failing.is_some_and(|failing| !see(Ref::Cell(failing.cell))) {
            self.failing = None;
        }
        self.parts.refs(see)
            && self.lines.refs(see)
            && self.log.refs(see)
            && self.bags.refs(see)
            && self.trouble.refs(see)
            && self.holdups.refs(see)
            && self.books.refs(see)
            && self.wishes.refs(see)
    }
}
