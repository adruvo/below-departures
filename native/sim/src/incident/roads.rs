//! Roads that are dug up: below an airport tractors drive, above it carts cross, until somebody closes one.

use crate::content::Airport;
use crate::grid::Cell;
use crate::incident::Effect;
use crate::part::PartId;
use crate::world::World;

impl Airport {
    /// The roads a cart crosses on its way between two stations.
    pub fn roads_between(&self, from: Cell, to: Cell) -> impl Iterator<Item = u8> {
        let crosses = move |start: i16, length: i16, one: i16, other: i16| {
            one.min(other) < start && one.max(other) >= start + length
        };
        (0u8..).zip(&self.tunnels).filter_map(move |(road, area)| {
            let is_crossed = if area.h > area.w {
                crosses(area.x, area.w, from.x, to.x)
            } else {
                crosses(area.y, area.h, from.y, to.y)
            };
            is_crossed.then_some(road)
        })
    }
}

impl World {
    /// Whether nobody gets across this road right now.
    pub fn is_road_closed(&self, road: u8) -> bool {
        let now = self.flights.now;
        self.effects.iter().any(|active| {
            matches!(active.effect, Effect::CloseRoad { road: closed, from, until }
                if closed == road && (from..until).contains(&now))
        })
    }

    /// Starts of cart lines whose way leads over a closed road.
    pub(crate) fn closed_carts(&self) -> Vec<PartId> {
        if !self.effects.iter().any(|active| matches!(active.effect, Effect::CloseRoad { .. })) {
            return Vec::new();
        }
        let starts = self.network.keepers.iter().copied();
        starts.filter(|cart| self.is_way_closed(*cart)).collect()
    }

    /// Whether the way of a cart leads over a closed road.
    pub(crate) fn is_way_closed(&self, cart: PartId) -> bool {
        let spec = &self.layout.part(cart).spec;
        let roads = spec.partner().map(|to| self.content.airport.roads_between(spec.cell, to));
        roads.into_iter().flatten().any(|road| self.is_road_closed(road))
    }
}
