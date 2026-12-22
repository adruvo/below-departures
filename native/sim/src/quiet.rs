//! Hours in which nothing asks for the player. They may be skipped.

use crate::bag::BagId;
use crate::flight::GROUND_TICKS;
use crate::part::PartKind;
use crate::trouble::Trouble;
use crate::units::seconds;
use crate::world::{Time, World};

/// Skipping stops this long before the next thing happens, and shorter waits are not skipped.
const NOTICE_TICKS: u32 = seconds(1);
const SHORTEST_SKIP: u32 = seconds(3);

impl World {
    /// Ticks that can be skipped: until then no bag comes, none moves on, no gate opens and
    /// nothing goes wrong. `None` while something is going on.
    pub fn quiet_ticks(&self) -> Option<u32> {
        if self.time == Time::Night || !self.is_calm() {
            return None;
        }
        let now = self.flights.now;
        let longest_lead = self.layout.iter().map(|(_, part)| part.spec.lead()).max().unwrap_or(0);
        let flights = self.flights.active().flat_map(|(_, flight)| {
            [
                flight.arrivals.get(flight.next).map_or(u32::MAX, |bag| bag.tick),
                flight.announced,
                flight.open.saturating_sub(seconds(longest_lead).max(GROUND_TICKS)),
                flight.open,
                flight.close,
            ]
        });
        let trouble = match self.trouble {
            Some(Trouble::Fog { from, .. } | Trouble::Strike { from, .. }) => from,
            Some(Trouble::Motor { at, .. } | Trouble::Team { at, .. }) => at,
            Some(Trouble::GateChange { .. }) | None => u32::MAX,
        };
        let next = flights.chain([trouble]).filter(|tick| *tick > now).min()?;
        let wait = (next - now).checked_sub(NOTICE_TICKS)?;
        (next < u32::MAX && wait >= SHORTEST_SKIP).then_some(wait)
    }

    /// Every bag below stands and waits for its gate, and nothing works.
    fn is_calm(&self) -> bool {
        let waits = |bag: BagId| {
            let bag = self.bags.get(bag);
            self.flights.is_waiting(bag.flight, 0)
        };
        let stands = self.network.iter().all(|(_, line)| line.standing == line.items().len());
        stands
            && self.layout.iter().all(|(_, part)| {
                part.node.inside().next().is_none() || part.spec.kind == PartKind::Tower
            })
            && self.bags.ids().all(waits)
    }
}
