//! One fuse for a whole building with little power. Only what works draws power. Drawing more than
//! the limit heats the fuse, the more the faster; when it is hot enough everything stands still
//! until somebody has put in a new one. Going easy lets it cool down.

use serde::{Deserialize, Serialize};

use crate::cause::{Cause, Spot};
use crate::content::Content;
use crate::event::Event;
use crate::grid::Cell;
use crate::incident::Effect;
use crate::units::{TICKS_PER_SECOND, seconds};
use crate::world::{Time, World};

/// Twice the limit blows the fuse after so many seconds, one and a half times after double of it.
pub(crate) const PATIENCE: u32 = 6;
/// How long it is dark.
pub const DARK_TICKS: u32 = seconds(8);
/// A shed is only so deep.
const MOST_TIMES: u32 = 3;

#[derive(Clone, Copy, Debug, PartialEq, Eq, Default, Serialize, Deserialize)]
pub struct Fuse {
    /// Power above the limit so far, minus what was left below it.
    heat: u32,
    /// Ticks until the light comes back.
    pub dark: u32,
    /// What everything together takes now, averaged over about a second.
    pub draw: u32,
    /// The most of the day.
    pub peak: u32,
    /// How often it blew today.
    pub blown: u32,
}

impl Fuse {
    pub fn is_dark(&self) -> bool {
        self.dark > 0
    }

    /// 0 when it is cold, 1000 when it blows.
    pub fn heat_permille(&self, limit: u32, patience: u32) -> u32 {
        (u64::from(self.heat) * 1000 / u64::from((limit * seconds(patience)).max(1))) as u32
    }
}

/// Hours of a day with less power than on others, or more.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Spell {
    pub from: u32,
    pub to: u32,
    /// So much of it there is.
    pub percent: u32,
}

/// Ticks until somebody has changed the fuse for the so many-th time of a day. Where the shed is far away the next one
/// lies further back.
pub fn dark_ticks(content: &Content, blown: u32) -> u32 {
    let times = blown.clamp(1, MOST_TIMES);
    content.airport.dark_seconds.map_or(DARK_TICKS, |dark| seconds(dark) * times)
}

impl World {
    /// How hot the fuse is, 0 where there is none and 1000 when it blows.
    pub fn fuse_warmth(&self) -> u32 {
        self.power_now().map_or(0, |limit| self.fuse.heat_permille(limit, self.fuse_patience()))
    }

    /// What the building can give at this hour. By night it is what it gives on most of the day.
    pub fn power_now(&self) -> Option<u32> {
        let limit = self.power_limit()?;
        let now = self.flights.now / TICKS_PER_SECOND;
        let is_day = self.time == Time::Day;
        let mut spells = self.content.airport.spells.iter();
        let is_now = |spell: &&Spell| is_day && (spell.from..spell.to).contains(&now);
        let planned = spells.find(is_now).map_or(100, |spell| spell.percent);
        let now = self.flights.now;
        let asked = self.effects.iter().filter_map(|active| match active.effect {
            Effect::Power { percent, until } if now < until => Some(percent),
            _ => None,
        });
        Some(asked.fold(limit * planned / 100, |limit, percent| limit * percent / 100))
    }

    /// Counts the power of the last tick. Returns whether the fuse blows.
    fn heat_fuse(&mut self, draw: u32, limit: u32) -> bool {
        let most = limit * seconds(self.fuse_patience());
        let fuse = &mut self.fuse;
        let smooth = TICKS_PER_SECOND;
        fuse.draw = (fuse.draw * (smooth - 1) + draw).div_ceil(smooth);
        fuse.peak = fuse.peak.max(fuse.draw);
        fuse.heat = (fuse.heat + draw).saturating_sub(limit);
        fuse.heat >= most
    }

    /// Watches the fuse after a tick in which everything drew `draw`.
    pub(crate) fn watch_fuse(&mut self, draw: u32) {
        let Some(limit) = self.power_now() else { return };
        if self.fuse.is_dark() {
            self.fuse.dark -= 1;
            if self.fuse.dark == 0 {
                self.events.push(Event::PowerBack);
            }
            return;
        }
        if !self.heat_fuse(draw, limit) {
            return;
        }
        let cell = self.hungriest();
        let blown = self.fuse.blown + 1;
        let dark = dark_ticks(&self.content, blown);
        self.fuse = Fuse { dark, heat: 0, draw: 0, blown, ..self.fuse };
        self.events.push(Event::FuseBlown { cell });
        let (now, spot) = (self.flights.now, Spot::new(Cause::FuseBlown, cell));
        let below: Vec<_> = self.bags.ids().collect();
        for id in below {
            self.bags.get_mut(id).waits.add(spot, now, dark, false);
        }
    }

    /// Where the most power goes: a loop as a whole, or one belt with everything on it.
    pub(crate) fn hungriest(&self) -> Cell {
        let tile = self.content.part(crate::part::PartKind::SorterTrack).energy;
        let rings = self.network.rings.iter().map(|ring| (ring.draw(tile), ring.tiles[0].cell));
        let lines = self.network.iter().filter(|(_, line)| line.draw() > 0);
        let lines = lines.map(|(_, line)| (line.draw(), line.lanes[0].cell));
        rings.chain(lines).max().map_or(Cell::default(), |(_, cell)| cell)
    }
}
