//! Wishes about the hour: what runs at once, what stands still for a while, who comes together.

use super::group::breach;
use super::ledger::{Load, Watched, Wishes};
use super::{Breach, Slip, Wish};
use crate::bag::{BagId, Bags};
use crate::grid::{Area, Cell};
use crate::layout::Layout;
use crate::line::NO_LINE;
use crate::network::Network;
use crate::units::seconds;

/// Whoever comes so long after the one before belongs to the next team.
const PAUSE: u32 = seconds(2);

/// The hall as it is in one tick.
pub(crate) struct Hall<'a> {
    pub layout: &'a Layout,
    pub network: &'a Network,
    pub bags: &'a Bags,
    /// The lights are out and everything stands.
    pub is_dark: bool,
}

impl Hall<'_> {
    /// Somebody who moves on a piece of the floor, on a belt or on a tray. Carts fly above it.
    fn stirs_in(&self, area: Area) -> Option<(BagId, Cell)> {
        if self.is_dark {
            return None;
        }
        let on_belt = || area.cells().find_map(|cell| Some((self.moves_on(cell)?, cell)));
        let rings = self.network.rings.iter();
        let mut trays = rings.flat_map(|ring| ring.tiles.iter().zip(&ring.trays));
        let on_tray = trays.find(|(tile, tray)| tray.is_some() && area.contains(tile.cell));
        on_tray.and_then(|(tile, tray)| Some(((*tray)?, tile.cell))).or_else(on_belt)
    }

    /// Somebody who moves on a belt of this field.
    fn moves_on(&self, cell: Cell) -> Option<BagId> {
        let part = self.layout.part_at(cell)?;
        let mut lines = part.lines.iter().filter(|id| **id != NO_LINE);
        lines.find_map(|id| {
            let line = self.network.line(*id);
            let lane = line.lanes.iter().find(|lane| lane.cell == cell)?;
            let moving = line.fronts().skip(line.standing);
            let mut here = moving.skip_while(|(_, front)| *front > lane.start + lane.length);
            here.next().filter(|(_, front)| *front > lane.start).map(|(item, _)| item.bag)
        })
    }
}

impl Wishes {
    /// Whether somebody stands at the windows now.
    pub(crate) fn is_show(&self, now: u32) -> bool {
        let is_open = |watched: &Watched| match watched.wish {
            Wish::Show { from, to } => (seconds(from)..seconds(to)).contains(&now),
            _ => false,
        };
        self.iter().any(is_open)
    }

    /// What has to be looked at in every tick. `draw` is the power of the last second.
    pub(crate) fn watch_clock(
        &mut self,
        hall: &Hall,
        now: u32,
        draw: u32,
        hungriest: impl Fn() -> Cell,
    ) {
        for watched in self.iter_mut() {
            match watched.wish {
                Wish::Dim { most } => {
                    let peak = watched.house.peak;
                    watched.house.peak = peak.max(draw);
                    if draw > most && peak <= most {
                        watched.slip(Breach::new(Slip::TooBright, hungriest(), now).count(draw));
                    }
                }
                Wish::Hush { area, from, to } if (seconds(from)..seconds(to)).contains(&now) => {
                    match hall.stirs_in(area) {
                        None => watched.house.still += 1,
                        Some((bag, cell)) => {
                            let bag = hall.bags.get(bag);
                            watched.slip(Breach::new(Slip::Stirred, cell, now).of(bag));
                        }
                    }
                }
                _ => {}
            }
        }
    }
}

impl Watched {
    /// Bags of a flight, those together that got in without a pause.
    fn teams(&self, flight: u8) -> Vec<Vec<&Load>> {
        let mut teams: Vec<Vec<&Load>> = Vec::new();
        for load in self.loads_of(flight) {
            let is_next = |team: &&mut Vec<&Load>| {
                team.last().is_some_and(|last| load.at - last.at < PAUSE)
            };
            match teams.last_mut().filter(is_next) {
                Some(team) => team.push(load),
                None => teams.push(vec![load]),
            }
        }
        teams
    }

    /// Bags that came in a whole team.
    pub(super) fn in_teams(&self, size: u32) -> u32 {
        let teams = self.flights.iter().flat_map(|flight| self.teams(*flight));
        let bags = teams.map(|team| team.len() as u32);
        bags.filter(|bags| *bags == size).sum()
    }

    /// The first bag that came with too few or too many, when too many of them did.
    pub(super) fn loose_team(&self, size: u32, percent: u32) -> Option<Breach> {
        if self.in_teams(size) * 100 >= self.loads.len() as u32 * percent {
            return None;
        }
        let teams = self.flights.iter().flat_map(|flight| self.teams(*flight));
        let team = teams.into_iter().find(|team| team.len() as u32 != size)?;
        Some(breach(Slip::LooseTeam, team[0]).count(team.len() as u32))
    }
}
