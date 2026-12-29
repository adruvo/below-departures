//! The one thing worth improving tomorrow, for the page the player reads at night: what cost the
//! most bags, or when nearly none were lost,
//! what keeps the nearest medal away.

use serde::{Deserialize, Serialize};

use crate::books::works::{Gives, WorkDef};
use crate::cause::{Cause, Damage, Traffic};
use crate::content::Content;
use crate::grid::Cell;
use crate::line::Line;
use crate::part::PartKind;
use crate::rates;
use crate::report::Report;
use crate::units::{SPEED_BELT, TILE};
use crate::world::World;

/// More than one lost bag in this many and nothing else matters.
const CLEAN: u32 = 50;
/// So many bags lost to one mistake in the plan are worth a word on any day.
const DOZEN: u32 = 12;
/// A belt that fewer than one of this many bags used is a quiet one.
const QUIET: u32 = 20;
/// Shorter belts are joints between machines. Nobody can do without them.
const LONG_BELT: i32 = 4 * TILE;

#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Medal {
    OnTime,
    Compact,
    Energy,
}

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(tag = "about", rename_all = "snake_case")]
pub enum Tip {
    /// Most of the damage has this cause.
    Loss {
        damage: Damage,
        /// So many evenings before this one it was the same cause: whoever hears it again needs to
        /// hear more.
        #[serde(default)]
        again: u8,
        #[serde(default)]
        proof: Proof,
    },
    /// The nearest medal. `value` has to become `goal` for the next `level`.
    Medal {
        medal: Medal,
        level: u8,
        value: u32,
        goal: u32,
        /// For the compact one: so many fields less and it is there.
        fields: u32,
        /// A long belt that hardly anybody uses is the first to go, or to become slower.
        quiet: Option<QuietBelt>,
    },
}

/// Numbers of the day that show the advice is right, and what else would help.
#[derive(Clone, Debug, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct Proof {
    /// What the day asked of the place.
    pub traffic: Traffic,
    /// Bags a minute it takes, 0 for what never holds anybody up.
    pub takes: u32,
    /// A store or tower that stayed empty because another one before it keeps all bags.
    pub idle: Option<Cell>,
    /// A building work that answers this, not built yet.
    pub work: Option<String>,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct QuietBelt {
    pub cell: Cell,
    /// Bags that came along all day.
    pub bags: u32,
}

impl Tip {
    /// Looks at the day that has just ended. `last` is what was said the evening before. `None` when
    /// there is nothing left to improve.
    pub(crate) fn find(world: &mut World, report: &Report, last: Option<&Self>) -> Option<Self> {
        let mended: u32 = open_or_mended(report, true).map(|damage| damage.bags).sum();
        let lost = report.losses.values().sum::<u32>().saturating_sub(mended);
        let is_let_down = report.contracts.iter().any(|contract| !contract.met);
        // A mistake in the plan costs the same tomorrow, however few they were.
        let worst = open_or_mended(report, false).next();
        let is_plan =
            worst.is_some_and(|damage| damage.why.cause.is_plan() && damage.bags >= DOZEN);
        let loss = worst.map(|damage| Tip::Loss {
            damage: damage.clone(),
            again: last.map_or(0, |last| last.said(damage.why.cause)),
            proof: Proof::of(world, damage),
        });
        if loss.is_some() && (is_let_down || is_plan || lost * CLEAN > report.planned) {
            return loss;
        }
        let medals = open_medals(&world.content, report).into_iter();
        // What keeps that one away is a loss, or nothing that is still wrong.
        let medals = medals.filter(|(medal, ..)| *medal != Medal::OnTime || loss.is_some());
        // Fields can only go where a long belt lies idle. One on which bags wait has earned its room.
        let mut medals = medals.filter(|(medal, ..)| {
            *medal != Medal::Compact || quiet_belt(world, *medal, report.delivered).is_some()
        });
        // The few that were lost are told when no medal has anything to say.
        let Some((medal, level, value, goal)) = medals.next().filter(|one| one.0 != Medal::OnTime)
        else {
            return loss;
        };
        let fields = match medal {
            Medal::Compact => world.tiles().saturating_sub(report.delivered * 100 / goal.max(1)),
            _ => 0,
        };
        let quiet = quiet_belt(world, medal, report.delivered);
        Some(Tip::Medal { medal, level, value, goal, fields, quiet })
    }
}

impl Tip {
    /// How many evenings in a row it was this cause, with this tip.
    fn said(&self, cause: Cause) -> u8 {
        match self {
            Tip::Loss { damage, again, .. } if damage.why.cause == cause => again.saturating_add(1),
            _ => 0,
        }
    }
}

impl Proof {
    fn of(world: &mut World, damage: &Damage) -> Self {
        let place = damage.why.place;
        let kind = world.layout.part_at(place).map(|part| part.spec.kind);
        let traffic = world.traffic_at(place).unwrap_or_default();
        let takes = kind.and_then(|kind| rates::of(&world.content, kind)).unwrap_or(0);
        let helper = match damage.why.cause {
            Cause::TooSlow if matches!(kind, Some(PartKind::Scanner | PartKind::SecondLook)) => {
                Some(PartKind::BigScanner)
            }
            Cause::RackFull
            | Cause::RackMixed
            | Cause::TooEarly
            | Cause::ShutGate
            | Cause::Upset => Some(PartKind::Tower),
            _ => None,
        };
        let work = helper.and_then(|part| world.work_with(part)).map(|work| work.id.clone());
        let is_about_room = helper == Some(PartKind::Tower);
        let idle = if is_about_room { world.idle_store() } else { None };
        Self { traffic, takes, idle, work }
    }
}

impl World {
    /// A building work with this machine that can still be had.
    fn work_with(&self, part: PartKind) -> Option<&WorkDef> {
        let mut works = self.content.airport.works.iter().filter(|_| self.are_works_open());
        works.find(|work| {
            work.gives == Gives::Machine { part }
                && !self.has_work(&work.id)
                && self.chosen_instead(&work.id).is_none()
        })
    }

    /// The first store that gets nothing because another one before it keeps every bag.
    fn idle_store(&mut self) -> Option<Cell> {
        let stores = self.layout.iter().filter(|(_, part)| part.spec.kind.is_store());
        let mut cells: Vec<Cell> = stores.map(|(_, part)| part.spec.cell).collect();
        cells.sort_unstable();
        let is_idle = |cell: &Cell| self.traffic_at(*cell).is_some_and(|one| one.before.is_some());
        cells.into_iter().find(is_idle)
    }
}

/// The damage of the day, the dearest first: what is still wrong, or what the player has mended.
fn open_or_mended(report: &Report, is_mended: bool) -> impl Iterator<Item = &Damage> {
    let damages = report.damages.iter();
    damages.filter(move |damage| (damage.why.cause == Cause::Mended) == is_mended)
}

/// Medals below gold with the next level, the value of the day and the one to reach. The nearest
/// comes first.
fn open_medals(content: &Content, report: &Report) -> Vec<(Medal, u8, u32, u32)> {
    let limits = &content.airport.medals;
    let next = |value: u32, steps: [u32; 3], is_short: fn(u32, u32) -> bool| {
        let step = steps.iter().position(|goal| is_short(value, *goal))?;
        Some((step as u8 + 1, value, steps[step]))
    };
    let rising = |value, steps| next(value, steps, |value, goal| value < goal);
    let falling = |value, steps| next(value, steps, |value, goal| value > goal);
    let mut open: Vec<(Medal, u8, u32, u32)> = [
        (Medal::OnTime, rising(report.on_time, limits.on_time)),
        (Medal::Compact, rising(report.compact, limits.compact)),
        (Medal::Energy, falling(report.energy, limits.energy)),
    ]
    .into_iter()
    .filter_map(|(medal, next)| next.map(|(level, value, goal)| (medal, level, value, goal)))
    .collect();
    open.sort_by_key(|(_, _, value, goal)| value.abs_diff(*goal) * 1000 / value.max(goal).max(&1));
    open
}

/// The long belt that did the least for its room, or for its power, when it did very little.
fn quiet_belt(world: &World, medal: Medal, delivered: u32) -> Option<QuietBelt> {
    world
        .network
        .iter()
        .filter(|(_, line)| line.length >= LONG_BELT && is_only_belts(world, line))
        .filter(|(_, line)| medal == Medal::Compact || line.speed > SPEED_BELT)
        .map(|(_, line)| (line, world.heat.passes_of(&world.layout, line)))
        .filter(|(_, bags)| bags * QUIET < delivered)
        .max_by_key(|(line, bags)| (line.length as u32 / (bags + 1), line.key()))
        .map(|(line, bags)| QuietBelt { cell: line.lane_at(line.length / 2).cell, bags })
}

/// Racks are empty for most of the day and still worth their room.
fn is_only_belts(world: &World, line: &Line) -> bool {
    line.lanes.iter().all(|lane| {
        let kind = world.layout.part(lane.part).spec.kind;
        kind.is_belt() || kind == PartKind::Reader
    })
}
