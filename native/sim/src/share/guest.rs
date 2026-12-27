//! What becomes of a code: a visit, parts in the hand, or the same machine once more.

use std::sync::Arc;

use crate::bag::Bags;
use crate::books::Signed;
use crate::command::Command;
use crate::content::{Content, Names};
use crate::evening::night::Eve;
use crate::gates::Berth;
use crate::layout::Layout;
use crate::part::{Config, PartSpec};
use crate::rule::Condition;
use crate::scenario::GUEST;
use crate::share::{ShareError, Shared, Tomorrow};
use crate::world::World;

impl World {
    /// The whole airport as a code.
    pub fn share(&self) -> Shared {
        let bought = self.content.airport.parcels.iter().enumerate();
        let bought = bought.filter(|(id, parcel)| parcel.cost > 0 && self.layout.owns_parcel(*id));
        let gates = self.flights.active().map(|(id, _)| {
            let code = self.content.airport.flights[usize::from(id)].code.clone();
            // Tomorrow's news will send this one away once more.
            (code, self.usual_stand(id))
        });
        // Stories stay at home.
        let is_told =
            |id: &str| self.content.incident(id).is_some_and(|incident| incident.when.is_some());
        let tomorrow = Tomorrow {
            seed: self.seed,
            day: self.books.day,
            clock: self.clock,
            bags: self.bags.next_serial(),
            growth: self.books.endless.growth,
            is_calm: self.incidents.iter().all(|incident| is_told(&incident.id)),
        };
        Shared::Airport {
            airport: self.content.airport.id.clone(),
            names: Names::of(&self.content.airport),
            parcels: bought.map(|(id, _)| id).collect(),
            works: self.books.works.clone(),
            livery: self.books.livery,
            contracts: self.books.signed.iter().map(|signed| signed.contract.clone()).collect(),
            parts: own_parts(&self.layout),
            gates: gates.collect(),
            tomorrow: Some(tomorrow),
            eve: self.tonight().map(Box::new),
        }
        .with_names_used()
    }

    fn tonight(&self) -> Option<Eve> {
        let mine = self.calendar().and_then(|calendar| self.books.eve(&calendar));
        mine.or_else(|| self.visited.clone())
    }

    /// Parts of a code as they can stand here: rules nobody here can follow are gone.
    pub fn fit_parts(&self, shared: Shared) -> Vec<PartSpec> {
        let is_home = shared.airport() == self.content.airport.id;
        let shared = if is_home { shared.at_home(&self.content) } else { shared };
        let mut parts = match shared {
            Shared::Blueprint { parts, .. } | Shared::Airport { parts, .. } => parts,
        };
        for part in &mut parts {
            let is_local = part.rule().is_some_and(|rule| {
                matches!(rule.condition, Condition::Flight { .. } | Condition::Gate { .. })
            });
            if (is_local && !is_home) || !self.is_valid_config(part, &part.config) {
                part.config = Config::None;
            }
        }
        parts
    }

    /// The orders that make this airport like the one of a code, as far as there is money for it.
    pub fn orders_of(&self, shared: Shared) -> Vec<Command> {
        if shared.airport() != self.content.airport.id {
            return Vec::new();
        }
        let shared = shared.at_home(&self.content);
        let moves = match &shared {
            Shared::Airport { gates, .. } => gates.iter(),
            Shared::Blueprint { .. } => [].iter(),
        };
        let moves = moves.filter_map(|(code, stand)| {
            let flight = self.content.flight_id(code)?;
            Some(Command::MoveFlight { flight, stand: *stand })
        });
        let mut orders: Vec<Command> = moves.collect();
        let place = self.affordable(self.fit_parts(shared));
        orders.push(Command::Edit { remove: Vec::new(), place });
        orders
    }

    /// Opens somebody's airport as a guest. Nothing of it reaches the career.
    pub fn visit(content: Arc<Content>, shared: Shared, seed: u64) -> Result<Self, ShareError> {
        if shared.airport() != content.airport.id {
            return Err(ShareError::Impossible);
        }
        let shared = shared.at_home(&content);
        let Shared::Airport {
            parcels, works, livery, contracts, parts, gates, tomorrow, eve, ..
        } = shared
        else {
            return Err(ShareError::Impossible);
        };
        let calendar = content.calendar.as_ref().zip(eve.clone());
        let day = tomorrow.map_or(1, |tomorrow| tomorrow.day);
        let content = calendar.map_or_else(
            || Content::clone(&content),
            |(calendar, eve)| calendar.turn(&content, &eve, day),
        );
        let content = content.dealt(GUEST, 0).expect("the content was checked");
        let seed = tomorrow.map_or(seed, |tomorrow| tomorrow.seed);
        let mut world = Self::bare(Arc::new(content), seed);
        world.visited = eve.map(|eve| *eve);
        world
            .books
            .parts
            .extend(world.content.airport.unlocks.iter().flat_map(|unlock| &unlock.parts));
        world.books.groups = (0..world.content.airport.unlocks.len()).collect();
        parcels.into_iter().for_each(|parcel| world.layout.own_parcel(parcel));
        for id in works {
            let gives = world.content.work(&id).map(|work| work.gives);
            let gives = gives.filter(|_| !world.has_work(&id)).ok_or(ShareError::Impossible)?;
            world.finish_work(&id, gives);
        }
        world.check_paint(livery).map_err(|_| ShareError::Impossible)?;
        world.books.livery = livery;
        world.books.signed.clear();
        for id in contracts {
            let contract = world.content.contract(&id).filter(|_| !world.books.has_signed(&id));
            let contract = contract.ok_or(ShareError::Impossible)?;
            if contract.needs.as_ref().is_some_and(|work| !world.has_work(work)) {
                return Err(ShareError::Impossible);
            }
            world.books.signed.push(Signed::new(&id, true));
        }
        world.books.money = u32::MAX;
        let plan = world.check_edit(&[], &parts).map_err(|_| ShareError::Impossible)?;
        if !plan.gone.is_empty() {
            return Err(ShareError::Impossible);
        }
        for part in plan.new {
            world.layout.place(part);
        }
        world.books.money = world.content.airport.money;
        world.assemble_all();
        if let Some(Tomorrow { day, clock, bags, growth, .. }) = tomorrow {
            world.clock = clock;
            world.bags = Bags::with_next_serial(bags);
            world.books.day = day;
            world.books.endless.growth = growth;
        }
        world.take_gates(&gates)?;
        world.prepare_day();
        if tomorrow.is_some_and(|tomorrow| tomorrow.is_calm) {
            world.call_off_incidents();
        }
        Ok(world)
    }

    /// Sends flights where they leave from in the airport of the host. The others look for a gate.
    fn take_gates(&mut self, gates: &[(String, u8)]) -> Result<(), ShareError> {
        self.flights.list.iter_mut().for_each(|flight| flight.berth = Berth::New);
        for (code, stand) in gates {
            let flight = self.content.flight_id(code).filter(|_| {
                usize::from(*stand) < self.content.airport.stands.len()
                    && self.is_stand_built(*stand)
            });
            let flight = self.flights.get_mut(flight.ok_or(ShareError::Impossible)?);
            flight.stand = *stand;
            flight.berth = Berth::Chosen;
        }
        Ok(())
    }

    /// The longest start of a list of parts that can stand here and be paid.
    pub fn affordable(&self, mut parts: Vec<PartSpec>) -> Vec<PartSpec> {
        let can_stand = |parts: &Vec<PartSpec>| {
            self.check(&Command::Edit { remove: Vec::new(), place: parts.clone() }).is_ok()
        };
        while !parts.is_empty() && !can_stand(&parts) {
            parts.truncate(parts.len() - (parts.len() / 32).max(1));
        }
        parts
    }
}

/// Everything the player has built, in the order of the floor.
fn own_parts(layout: &Layout) -> Vec<PartSpec> {
    let parts = layout.sorted_ids().into_iter().map(|id| &layout.part(id).spec);
    parts.filter(|spec| !spec.kind.is_fixed()).cloned().collect()
}
