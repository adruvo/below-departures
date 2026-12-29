//! Where bags come from and where planes stand: the desks upstairs and what the board announces.

use crate::bag::{Bag, BagId, Screening};
use crate::event::{Event, Motion, MotionKind};
use crate::flight::GROUND_TICKS;
use crate::line::{LineId, NO_LINE};
use crate::part::OUT_FRONT;
use crate::world::World;

impl World {
    pub(crate) fn announce(&mut self) {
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
    pub(crate) fn check_in(&mut self) {
        let now = self.flights.now;
        for id in 0..self.flights.list.len() {
            loop {
                let flight = &mut self.flights.list[id];
                let next = flight.arrivals.get(flight.next).filter(|_| flight.active);
                let Some(arrival) = next.filter(|arrival| arrival.tick <= now) else { break };
                let length = self.content.bag(arrival.kind).length;
                let source = arrival.source;
                let is_transfer = self.content.airport.sources[usize::from(source)].hatch;
                let bag = Bag {
                    priority: arrival.priority,
                    flagged: arrival.flagged,
                    team: arrival.team,
                    marked: arrival.marked,
                    born: now,
                    screening: if is_transfer { Screening::Cleared } else { Screening::Unscreened },
                    trace: self.wishes.trace(id as u8),
                    ..Bag::new(arrival.kind, id as u8, source, length)
                };
                flight.next += 1;
                let bag = self.bags.check_in(bag);
                self.queues[usize::from(source)].push_back(bag);
                // One at a time: whoever counts the bags of a flight counts this one last.
                let desk = self.content.airport.sources[usize::from(source)].cell;
                self.wishes.come(self.bags.get(bag), desk, &self.flights);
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

    /// Bags that lost their belt start again at their check-in hall, first in the queue.
    pub(crate) fn send_back(&mut self, bags: Vec<BagId>) {
        let mut bags: Vec<BagId> = bags.into_iter().flat_map(|id| self.open_box(id)).collect();
        bags.sort_unstable_by_key(|id| std::cmp::Reverse(self.bags.get(*id).serial));
        for id in bags {
            let source = self.bags.get(id).source as usize;
            self.queues[source].push_front(id);
        }
    }

    /// The bags of a box by themselves again. Any other bag stays what it is.
    fn open_box(&mut self, id: BagId) -> Vec<BagId> {
        if !self.bags.get(id).is_box() {
            return vec![id];
        }
        let bags = self.bags.remove(id).unpacked();
        bags.into_iter().map(|bag| self.bags.insert(bag)).collect()
    }

    /// Line that starts at a check-in opening.
    pub fn source_line(&self, source: usize) -> LineId {
        self.layout.part(self.sources[source]).lines[OUT_FRONT]
    }
}
