//! The one thing worth improving tomorrow, for the page the player reads at night: what cost the
//! most bags, or when nearly none were lost,
//! what keeps the nearest medal away.

use serde::{Deserialize, Serialize};

use crate::content::Content;
use crate::event::Loss;
use crate::grid::Cell;
use crate::line::Line;
use crate::part::PartKind;
use crate::report::Report;
use crate::units::{SPEED_BELT, TILE};
use crate::world::World;

/// More than one lost bag in this many and nothing else matters.
const CLEAN: u32 = 50;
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
    /// Most of the damage has this reason. `cell` is where to look: the place where it happened,
    /// or the worst jam when bags came too late.
    Loss { reason: Loss, bags: u32, cell: Option<Cell> },
    /// Most of the bags that ran out of time had waited in a rack or tower until their gate was open.
    /// `cell` is the one that kept the most.
    Kept { bags: u32, cell: Cell },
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

#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct QuietBelt {
    pub cell: Cell,
    /// Bags that came along all day.
    pub bags: u32,
}

impl Tip {
    /// Looks at the day that has just ended. `None` when there is nothing left to improve.
    pub(crate) fn find(world: &World, report: &Report) -> Option<Self> {
        let lost: u32 = report.losses.values().sum();
        let is_let_down = report.contracts.iter().any(|contract| !contract.met);
        if is_let_down || lost * CLEAN > report.planned {
            return loss(world, report);
        }
        let medals = open_medals(&world.content, report);
        let (medal, level, value, goal) = medals.into_iter().next()?;
        if medal == Medal::OnTime {
            return loss(world, report);
        }
        let fields = match medal {
            Medal::Compact => world.tiles().saturating_sub(report.delivered * 100 / goal.max(1)),
            _ => 0,
        };
        let quiet = quiet_belt(world, medal, report.delivered);
        Some(Tip::Medal { medal, level, value, goal, fields, quiet })
    }
}

/// The reason that cost the most money, which is how much an airline minds.
fn loss(world: &World, report: &Report) -> Option<Tip> {
    let weight = |reason: Loss, bags: u32| bags * reason.weight();
    let (reason, bags) =
        report.losses.iter().max_by_key(|(reason, bags)| weight(**reason, **bags))?;
    if matches!(reason, Loss::Late | Loss::LeftBehind)
        && let Some(tip) = kept(report)
    {
        return Some(tip);
    }
    let cell = match reason {
        Loss::Late | Loss::LeftBehind => report.slowest.map(|(cell, _)| cell),
        _ => world.books.worst_place(*reason),
    };
    Some(Tip::Loss { reason: *reason, bags: *bags, cell })
}

/// More than half of the bags that ran out of time have to come from there, otherwise a jam is to
/// blame.
fn kept(report: &Report) -> Option<Tip> {
    let lost = |reason: Loss| report.losses.get(&reason).copied().unwrap_or(0);
    let late = lost(Loss::Late) + lost(Loss::LeftBehind);
    let bags: u32 = report.kept.iter().map(|(_, bags)| bags).sum();
    let most = report.kept.iter().max_by_key(|(cell, bags)| (*bags, std::cmp::Reverse(*cell)))?;
    (bags * 2 > late).then_some(Tip::Kept { bags, cell: most.0 })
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
