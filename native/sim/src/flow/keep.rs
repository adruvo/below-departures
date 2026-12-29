//! Machines that hold bags on no belt: the crane of a tower, express carts, the goods lift. They
//! work once a tick, after all belts have moved.

use super::Flow;
use crate::bag::{BagId, Held};
use crate::event::MotionKind;
use crate::grid::Cell;
use crate::line::{LineEnd, NO_LINE};
use crate::node::{
    BOX_BAGS, CART_BAGS, CART_GAP_TICKS, CART_WAIT_TICKS, Cart, GOODS_BAGS, GOODS_TICKS,
    GOODS_WAIT_TICKS, Stowed, TOWER_BAGS, TOWER_TICKS,
};
use crate::order::Order;
use crate::part::{OUT_FRONT, PartId, PartKind};
use crate::units::{LONGEST_BAG, SPEED_CART, TILE};

/// Carts keep this distance.
const CART_LENGTH_TICKS: u32 = 5;
/// Carts need this long even between neighbours.
const SHORTEST_TRIP: u32 = 10;

/// Ticks a cart needs from one station to the other.
pub fn trip_ticks(from: Cell, to: Cell) -> u32 {
    let (dx, dy) = (i32::from(to.x) - i32::from(from.x), i32::from(to.y) - i32::from(from.y));
    let way = ((dx * dx + dy * dy) as u32 * (TILE * TILE) as u32).isqrt();
    (way / SPEED_CART as u32).max(SHORTEST_TRIP)
}

impl Flow<'_> {
    pub(super) fn step_keepers(&mut self) {
        for index in 0..self.network.keepers.len() {
            let id = self.network.keepers[index];
            match self.layout.part(id).spec.kind {
                PartKind::Tower => self.step_tower(id),
                PartKind::CartStart => self.step_cart(id),
                PartKind::CartEnd => self.unload(id),
                PartKind::BoxMachine => self.step_packer(id),
                _ => self.step_goods_lift(id),
            }
        }
    }

    /// Whether one more bag may go into the machine now.
    pub(super) fn has_place(&self, part: PartId) -> bool {
        let part = self.layout.part(part);
        let count = part.node.stock.len();
        match part.spec.kind {
            PartKind::Tower => count < TOWER_BAGS && part.node.wait == 0,
            PartKind::CartStart => count < CART_BAGS && part.node.away == 0,
            PartKind::BoxMachine => count < BOX_BAGS && part.node.away == 0,
            _ => count < GOODS_BAGS && part.node.away == 0,
        }
    }

    pub(super) fn stow(&mut self, part: PartId, bag: BagId) {
        let spec = &self.layout.part(part).spec;
        let spec_kind = spec.kind;
        if spec.kind.is_store() && self.must_wait(bag, spec.lead()) {
            self.note_held(part, bag);
        }
        if spec_kind == PartKind::CartStart {
            self.saw_cart(bag, part);
        }
        let part_state = self.layout.part_mut(part);
        part_state.node.stow(bag);
        match part_state.spec.kind {
            PartKind::Tower => part_state.node.wait = TOWER_TICKS,
            // The box waits for the next one from now on.
            PartKind::BoxMachine => part_state.node.wait = 0,
            _ => {}
        }
        self.note(part, MotionKind::Stored);
    }

    /// Whether a tower holds a bag of the same flight that has to go before this one.
    pub(super) fn is_out_of_turn(&self, tower: PartId, bag: BagId) -> bool {
        let part = self.layout.part(tower);
        let order = part.spec.order();
        if order == Order::AsTheyCame {
            return false;
        }
        let bag = self.bags.get(bag);
        let mut mine = part.node.stock.iter().map(|stowed| self.bags.get(stowed.bag));
        order.puts_back(bag.kind)
            && mine.any(|other| other.flight == bag.flight && !order.puts_back(other.kind))
    }

    /// Of the bags that may go, the one whose door closes first is next. Late ones come last.
    fn step_tower(&mut self, id: PartId) {
        self.use_energy(id);
        let part = self.layout.part_mut(id);
        let node = &mut part.node;
        node.wait = node.wait.saturating_sub(1);
        node.away = node.away.saturating_sub(1);
        if node.away > 0 || node.stock.is_empty() {
            return;
        }
        let lead = part.spec.lead();
        let part = self.layout.part(id);
        let order = part.spec.order();
        let due = part
            .node
            .stock
            .iter()
            .enumerate()
            .filter(|(_, stowed)| !self.must_wait(stowed.bag, lead))
            .min_by_key(|(_, stowed)| {
                let bag = self.bags.get(stowed.bag);
                let left = self.flights.ticks_to_close(bag.flight).unwrap_or(u32::MAX);
                (left, order.puts_back(bag.kind), bag.serial)
            })
            .map(|(index, _)| index);
        if let Some(index) = due
            && let Some(bag) = self.put_out(id, index)
        {
            self.note_left(bag);
            self.layout.part_mut(id).node.away = TOWER_TICKS;
            self.note(id, MotionKind::Released);
        }
    }

    /// Puts a bag from inside a machine onto the belt behind it, when that has room.
    pub(super) fn put_out(&mut self, id: PartId, index: usize) -> Option<BagId> {
        let line = self.lane(id, OUT_FRONT)?;
        if self.room(line, LONGEST_BAG) < 0 || self.overhang(LineEnd::Node(id), LONGEST_BAG) > 0 {
            return None;
        }
        let Stowed { bag, .. } = self.layout.part_mut(id).node.stock.remove(index);
        let (length, nature) = (self.bags.get(bag).length, self.nature(bag));
        let line = self.network.line_mut(line);
        line.push(bag, length, 0, nature);
        line.from = NO_LINE;
        let line = self.layout.part(id).lines[OUT_FRONT];
        self.heat.count(self.layout, self.network.line(line));
        self.saw_line(bag, line);
        Some(bag)
    }

    fn unload(&mut self, id: PartId) {
        if !self.layout.part(id).node.stock.is_empty() {
            self.put_out(id, 0);
        }
    }

    /// Fills a cart and sends it off. Carts stop behind each other in front of a full platform.
    fn step_cart(&mut self, id: PartId) {
        let part = self.layout.part_mut(id);
        let from = part.spec.cell;
        let Some(to) = part.spec.partner() else { return };
        part.node.away = part.node.away.saturating_sub(1);
        if !part.node.carts.is_empty() {
            self.travel(id, trip_ticks(from, to), to);
        }
        if !self.closed.contains(&id) && self.is_filled(id, CART_BAGS, CART_WAIT_TICKS) {
            let node = &mut self.layout.part_mut(id).node;
            let load = std::mem::take(&mut node.stock);
            self.saw_departure(&load, id);
            let node = &mut self.layout.part_mut(id).node;
            node.carts.push(Cart { gone: 0, load });
            node.away = CART_GAP_TICKS;
            self.note(id, MotionKind::CartLeft);
        }
    }

    fn travel(&mut self, id: PartId, trip: u32, to: Cell) {
        self.use_energy(id);
        let Some(end) = self.layout.at(to) else { return };
        let is_free = self.layout.part(end).node.stock.is_empty();
        let node = &mut self.layout.part_mut(id).node;
        let mut limit = trip;
        for cart in &mut node.carts {
            cart.gone = (cart.gone + 1).min(limit).max(cart.gone);
            limit = cart.gone.saturating_sub(CART_LENGTH_TICKS);
        }
        if is_free && node.carts[0].gone >= trip {
            let arrived = node.carts.remove(0);
            self.layout.part_mut(end).node.stock = arrived.load;
            self.note(end, MotionKind::CartArrived);
        }
    }

    /// Counts the time since the first bag. True when it is time to go.
    fn is_filled(&mut self, id: PartId, most: usize, patience: u32) -> bool {
        let node = &mut self.layout.part_mut(id).node;
        if node.stock.is_empty() {
            return false;
        }
        node.wait += 1;
        let goes = node.stock.len() >= most || node.wait >= patience;
        if goes {
            node.wait = 0;
        }
        goes
    }

    fn step_goods_lift(&mut self, id: PartId) {
        let away = self.layout.part(id).node.away;
        if away == 0 {
            if self.is_filled(id, GOODS_BAGS, GOODS_WAIT_TICKS) {
                self.layout.part_mut(id).node.away = 1;
                self.note(id, MotionKind::Lifted);
            }
            return;
        }
        self.use_energy(id);
        if away == GOODS_TICKS && !self.layout.part(id).node.stock.is_empty() {
            self.put_out(id, 0);
            return;
        }
        self.layout.part_mut(id).node.away = if away >= 2 * GOODS_TICKS { 0 } else { away + 1 };
    }

    pub(super) fn use_energy(&mut self, id: PartId) {
        let part = self.layout.part(id);
        let node = &part.node;
        let works = node.away > 0 || !node.stock.is_empty() || !node.carts.is_empty();
        *self.energy += u64::from(if works { self.content.part(part.spec.kind).energy } else { 0 });
    }

    /// Whether a store has to keep this bag for now. Nobody waits with a bag that was not read.
    pub(super) fn must_wait(&self, bag: BagId, lead: u32) -> bool {
        let bag = self.bags.get(bag);
        bag.read && self.flights.is_waiting(bag.flight, lead)
    }

    /// Remembers on a bag that it waits here for its gate. What held it up before does not matter
    /// any more: it would only have waited longer.
    pub(super) fn note_held(&mut self, store: PartId, bag: BagId) {
        let cell = self.layout.part(store).spec.cell;
        let bag = self.bags.get_mut(bag);
        bag.held = Some(Held { cell, left: None });
        bag.waits.forget();
    }

    /// Remembers when a store let a bag go: when that bag is late, this is where its time went.
    pub(super) fn note_left(&mut self, bag: BagId) {
        let now = self.flights.now;
        if let Some(held) = &mut self.bags.get_mut(bag).held {
            held.left = Some(held.left.unwrap_or(now));
        }
    }
}
