//! How many bags a minute a part takes, and how many tomorrow brings: numbers to plan with.

use serde::Serialize;

use crate::content::Content;
use crate::grid::Cell;
use crate::line::NO_LINE;
use crate::node::{
    BOX_BAGS, BOX_TICKS, CART_BAGS, CART_WAIT_TICKS, GOODS_BAGS, GOODS_TICKS, GOODS_WAIT_TICKS,
    LIFT_TICKS, SCAN_TICKS, SECOND_LOOK_TICKS, TOWER_BAGS, TOWER_TICKS, WRAP_TICKS,
};
use crate::part::{IN_BACK, PartId, PartKind};
use crate::ring::TRAY_TICKS;
use crate::shape;
use crate::units::{SPEED_BELT, SPEED_EXPRESS, SPEED_FAST, TICKS_PER_SECOND};
use crate::world::World;

const MINUTE: u32 = 60 * TICKS_PER_SECOND;
/// Bags are told in steps of this many: nobody counts them one by one.
const STEP: u32 = 5;
/// A machine that lets one bag through at a time also needs the time until the next one is there.
const NEXT_BAG_TICKS: u32 = 6;

/// Bags a minute with an ordinary mix, `None` for parts that never hold anybody up.
pub fn of(content: &Content, kind: PartKind) -> Option<u32> {
    let belt = |speed: i32| MINUTE * speed as u32 / content.ordinary_length();
    let one_by_one = |ticks: u32| MINUTE / (ticks + NEXT_BAG_TICKS);
    let bags = match kind {
        PartKind::Belt => belt(SPEED_BELT),
        PartKind::FastBelt => belt(SPEED_FAST),
        PartKind::ExpressBelt => belt(SPEED_EXPRESS),
        PartKind::SorterTrack => MINUTE / TRAY_TICKS,
        PartKind::Scanner => one_by_one(SCAN_TICKS),
        PartKind::SecondLook => one_by_one(SECOND_LOOK_TICKS),
        PartKind::Lift => one_by_one(LIFT_TICKS),
        PartKind::FoilWrapper => one_by_one(WRAP_TICKS),
        PartKind::BoxMachine => {
            let fill = belt(SPEED_FAST);
            MINUTE * BOX_BAGS as u32 / (MINUTE * BOX_BAGS as u32 / fill + BOX_TICKS)
        }
        PartKind::Tower => MINUTE / TOWER_TICKS,
        PartKind::CartStart => MINUTE * CART_BAGS as u32 / CART_WAIT_TICKS,
        PartKind::GoodsLift => MINUTE * GOODS_BAGS as u32 / (GOODS_TICKS * 2).max(GOODS_WAIT_TICKS),
        _ => return None,
    };
    Some(bags / STEP * STEP)
}

/// Bags of an ordinary mix that a part lets through in so many ticks.
pub(crate) fn loads(content: &Content, kind: PartKind, ticks: u32) -> u32 {
    of(content, kind).unwrap_or(0) * ticks / MINUTE / STEP * STEP
}

/// Bags of an ordinary mix that have room in one early store.
pub(crate) fn places_of_store(content: &Content) -> u32 {
    shape::store_length() as u32 / content.ordinary_length()
}

/// Bags that a part keeps at once, `None` for parts that keep none.
pub fn room_in(content: &Content, kind: PartKind) -> Option<u32> {
    match kind {
        PartKind::Tower => Some(TOWER_BAGS as u32),
        PartKind::BoxMachine => Some(BOX_BAGS as u32),
        PartKind::Store => Some(places_of_store(content)),
        _ => None,
    }
}

/// What comes through one opening, or leaves through one gate, on the coming day.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq, Serialize)]
pub struct Load {
    pub bags: u32,
    /// Most bags within one minute.
    pub peak: u32,
    /// Of a gate: bags of its largest flight, and how many of them one plain belt loads while the door is
    /// open.
    pub flight: u32,
    pub plain: u32,
}

/// Tomorrow by opening and by gate. A gate gets its bags in the time its flight boards; those of
/// flights whose gate nobody knows yet are not in it.
#[derive(Clone, Debug, Default, PartialEq, Eq, Serialize)]
pub struct Forecast {
    pub halls: Vec<Load>,
    pub gates: Vec<Load>,
}

/// What the part on a cell can do and what it does.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq, Serialize)]
pub struct PartUse {
    /// Bags a minute it takes, see [`of`].
    pub rate: Option<u32>,
    /// Bags that came by today, for belts.
    pub today: Option<u32>,
    /// Bags in it, or on the whole loop.
    pub held: Option<u32>,
    pub room: Option<u32>,
}

impl World {
    pub fn use_of(&self, cell: Cell) -> PartUse {
        let Some(id) = self.layout.at(cell) else { return PartUse::default() };
        let part = self.layout.part(id);
        let kind = part.spec.kind;
        let content = &self.content;
        let mut found = PartUse { rate: of(content, kind), ..PartUse::default() };
        if kind.is_belt() {
            let lines = part.lines.iter().filter(|line| **line != NO_LINE);
            let passes =
                lines.map(|line| self.heat.passes_of(&self.layout, self.network.line(*line)));
            found.today = passes.max();
        }
        let ring = kind.is_track().then(|| {
            self.network.rings.iter().find(|ring| ring.tiles.iter().any(|tile| tile.part == id))
        });
        (found.held, found.room) = match (kind, ring.flatten()) {
            (_, Some(ring)) => (Some(ring.load() as u32), Some(ring.trays.len() as u32)),
            (PartKind::Tower | PartKind::BoxMachine, _) => {
                (Some(part.node.stock.len() as u32), room_in(content, kind))
            }
            (PartKind::Store, _) => (Some(self.bags_in_store(id)), room_in(content, kind)),
            _ => (None, None),
        };
        found
    }

    fn bags_in_store(&self, id: PartId) -> u32 {
        let Some(line) = self.network.get(self.layout.part(id).lines[IN_BACK]) else { return 0 };
        let start = line.lanes.iter().find(|lane| lane.part == id).map_or(0, |lane| lane.start);
        line.fronts().take_while(|(_, front)| *front > start).count() as u32
    }

    pub fn forecast(&self) -> Forecast {
        let airport = &self.content.airport;
        let mut halls: Vec<Vec<u32>> = vec![Vec::new(); airport.sources.len()];
        let mut gates = vec![Load::default(); airport.stands.len()];
        for (id, flight) in self.flights.active() {
            for arrival in &flight.arrivals {
                halls[usize::from(arrival.source)].push(arrival.tick);
            }
            if self.flights.known_gate(id).is_none() {
                continue;
            }
            let gate = &mut gates[usize::from(flight.stand)];
            let bags = flight.arrivals.len() as u32;
            let boarding = flight.close.saturating_sub(flight.open).max(1);
            gate.bags += bags;
            gate.peak = gate.peak.max(bags * MINUTE / boarding.max(MINUTE));
            if bags > gate.flight {
                gate.flight = bags;
                gate.plain = self.door(id).plain;
            }
        }
        Forecast { halls: halls.into_iter().map(load_of).collect(), gates }
    }
}

fn load_of(ticks: Vec<u32>) -> Load {
    Load { bags: ticks.len() as u32, peak: busiest_minute(ticks), ..Load::default() }
}

/// The most of these moments within one minute.
pub(crate) fn busiest_minute(mut ticks: Vec<u32>) -> u32 {
    ticks.sort_unstable();
    let mut first = 0;
    let mut peak = 0;
    for (index, tick) in ticks.iter().enumerate() {
        while ticks[first] + MINUTE <= *tick {
            first += 1;
        }
        peak = peak.max(index - first + 1);
    }
    peak as u32
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_busiest_minute_is_found_wherever_it_lies() {
        let mut ticks: Vec<u32> = (0..10).map(|bag| bag * 600).collect();
        ticks.extend((0..30).map(|bag| 5_500 + bag * 10));
        assert_eq!(load_of(ticks), Load { bags: 40, peak: 32, ..Load::default() });
        assert_eq!(load_of(Vec::new()), Load::default());
    }
}
