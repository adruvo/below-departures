//! Pieces of a machine that a way leads through: scanners, places to wait, ways down. Each is drawn running east
//! and turned to where there is room for it.

use sim::bag::BagKind;
use sim::grid::{Cell, Dir};
use sim::hold::Until;
use sim::part::{Config, PartKind, PartSpec};
use sim::planner;
use sim::rule::{Condition, Rule, Status};
use sim::world::World;

use super::floor::Step;
use crate::canvas::Canvas;
use crate::machine::ring;
use crate::screened;
use crate::yard::{self, Bank, Yard};

/// Row in which pieces are drawn, and the same upstairs.
const ROW: i16 = 40;
const UPSTAIRS: i16 = Cell::new(0, ROW).other_floor().y;
/// Fields a rack is long.
const RACK: i16 = 5;
/// The last field of a row in front of a bar: a team of ten stands in three of them.
const QUEUE: i16 = 3;

/// Legs of a train of boxes that waits behind its machine.
const LEGS: i16 = 3;

/// When bags that wait may go on.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(super) enum When {
    /// Their gate is open.
    Open,
    /// It closes in less than so many seconds.
    Closing(u32),
}

impl When {
    fn rule(self) -> Rule {
        match self {
            When::Open => Rule { except: true, ..Rule::status(Status::Early) },
            When::Closing(seconds) => {
                Rule { condition: Condition::TimeLeft { seconds }, except: false, full: false }
            }
        }
    }
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(super) enum Piece {
    /// So many scanners side by side, each with a second look.
    Scanners {
        hall: usize,
        count: usize,
    },
    /// So many racks side by side.
    Racks {
        count: usize,
        lead: u32,
    },
    Towers {
        count: usize,
        lead: u32,
    },
    /// A sorter loop on which bags ride until it is time.
    Loop {
        bends: usize,
        when: When,
    },
    /// The same out of ordinary belts.
    Round {
        bends: usize,
        when: When,
    },
    /// A cart over so many fields.
    Cart {
        fields: i16,
    },
    /// A bar that lets so many go at once, and room for them in front of it.
    Bar {
        until: Until,
    },
    Slide {
        fragile: Option<BagKind>,
    },
    /// A box machine, and room for so many boxes behind it.
    Packer {
        boxes: i16,
    },
    /// Two lifts side by side, or one for goods.
    Lifts,
    GoodsLift,
    /// Bags of a rule go to the right, or everybody by turns.
    Door,
    Fork,
}

/// A drawn piece: where bags come in, and the first field behind each way out.
#[derive(Clone, Debug)]
pub(super) struct Block {
    pub parts: Vec<PartSpec>,
    pub entry: Step,
    pub outs: Vec<Step>,
}

impl Block {
    fn new(canvas: Canvas, entry: (i16, i16), outs: &[(i16, i16, Dir)]) -> Self {
        let out = |(x, y, dir): &(i16, i16, Dir)| (Cell::new(*x, *y), *dir);
        let entry = (Cell::from(entry), Dir::East);
        Self { parts: canvas.finish(), entry, outs: outs.iter().map(out).collect() }
    }

    /// The same piece with its way in on `cell`, turned right so many times.
    pub(super) fn at(&self, cell: Cell, turns: usize) -> Self {
        let turned = |step: &Step| {
            let marker = PartSpec::new(PartKind::Belt, step.0, step.1);
            let there = planner::moved(&[marker], self.entry.0, cell, turns);
            (there[0].cell, there[0].dir)
        };
        Self {
            parts: planner::moved(&self.parts, self.entry.0, cell, turns),
            entry: turned(&self.entry),
            outs: self.outs.iter().map(turned).collect(),
        }
    }
}

pub(super) fn draw(world: &World, piece: Piece, belt: PartKind) -> Block {
    let mut canvas = Canvas::default();
    let east = |x: i16| (x, ROW, Dir::East);
    match piece {
        Piece::Scanners { hall, count } => {
            let yard = Yard { scanners: count, lanes: [true; 2], ..plain(hall, belt) };
            canvas.extend(yard::scanners(world, yard, ROW));
            let end = yard::BEHIND_SCANNERS;
            canvas.put(PartSpec::new(belt, Cell::new(end, ROW), Dir::East));
            Block::new(canvas, (1, ROW), &[east(end + 1)])
        }
        Piece::Racks { count, lead } => racks(canvas, belt, count as i16, lead),
        Piece::Towers { count, lead } => {
            let room = [count.div_ceil(2), count / 2];
            let yard = Yard { bank: Bank::Towers(count), room, lead, ..plain(0, belt) };
            let end = yard::bank(&mut canvas, yard, ROW, 0);
            Block::new(canvas, (0, ROW), &[east(end)])
        }
        Piece::Loop { bends, when } => {
            let end = yard::carousel(&mut canvas, belt, (0, ROW), bends as i16, &when.rule());
            Block::new(canvas, (0, ROW), &[east(end)])
        }
        Piece::Round { bends, when } => round(canvas, belt, bends as i16, when),
        Piece::Cart { fields } => {
            canvas.extend(planner::cart(Cell::new(0, ROW), Cell::new(fields, ROW), 0));
            Block::new(canvas, (0, ROW), &[east(fields + 2)])
        }
        Piece::Bar { until } => {
            let (back, on) = (ROW + 1, ROW + 2);
            canvas.lay(
                belt,
                &[(0, ROW), (QUEUE, ROW), (QUEUE, back), (0, back), (0, on), (QUEUE + 1, on)],
            );
            let bar = PartSpec::new(PartKind::HoldBar, Cell::new(QUEUE + 1, on), Dir::East);
            canvas.put(PartSpec { config: Config::Hold(until), ..bar });
            Block::new(canvas, (0, ROW), &[(QUEUE + 2, on, Dir::East)])
        }
        Piece::Slide { fragile } => {
            canvas.extend(screened::way_down(belt, (0, UPSTAIRS), fragile));
            Block::new(canvas, (0, UPSTAIRS), &[east(3)])
        }
        Piece::Packer { boxes } => {
            canvas.put(PartSpec::new(PartKind::BoxMachine, Cell::new(0, ROW), Dir::East));
            let start = PartKind::BoxMachine.size().0;
            // There and back and there again, below the machine.
            let legs = ((boxes + LEGS - 1) / LEGS).max(2);
            let (far, back, on) = (start + legs, ROW + 1, ROW + 2);
            canvas.lay(belt, &[(start, ROW), (far, ROW), (far, back), (start, back), (start, on)]);
            canvas.lay(belt, &[(start, on), (far, on)]);
            Block::new(canvas, (0, ROW), &[(far, on, Dir::East)])
        }
        Piece::Lifts => {
            let fork = PartSpec::new(PartKind::Splitter, Cell::new(0, UPSTAIRS), Dir::East);
            canvas.put(fork);
            canvas.put(PartSpec::new(belt, Cell::new(0, UPSTAIRS - 1), Dir::East));
            for row in [UPSTAIRS, UPSTAIRS - 1] {
                canvas.put(PartSpec::new(PartKind::Lift, Cell::new(1, row), Dir::East));
            }
            canvas.lay(belt, &[(2, ROW - 1), (2, ROW), (3, ROW)]);
            Block::new(canvas, (0, UPSTAIRS), &[east(3)])
        }
        Piece::GoodsLift => {
            canvas.put(PartSpec::new(PartKind::GoodsLift, Cell::new(0, UPSTAIRS), Dir::East));
            Block::new(canvas, (0, UPSTAIRS), &[east(2)])
        }
        Piece::Door => {
            canvas.put(PartSpec::new(PartKind::Diverter, Cell::new(0, ROW), Dir::East));
            Block::new(canvas, (0, ROW), &[east(1), (0, ROW + 1, Dir::South)])
        }
        Piece::Fork => {
            canvas.put(PartSpec::new(PartKind::Splitter, Cell::new(0, ROW), Dir::East));
            Block::new(canvas, (0, ROW), &[east(1), (0, ROW + 1, Dir::South)])
        }
    }
}

fn plain(hall: usize, belt: PartKind) -> Yard {
    Yard {
        hall,
        belt,
        scanners: 1,
        lanes: [false; 2],
        bank: Bank::None,
        room: [0; 2],
        lead: 0,
        packs: false,
        odd: None,
    }
}

/// Bags are shared out down a column and meet again in another one.
fn racks(mut canvas: Canvas, belt: PartKind, count: i16, lead: u32) -> Block {
    canvas.put(PartSpec::new(belt, Cell::new(0, ROW), Dir::South));
    for step in 1..=count {
        let row = ROW + step;
        let share = if step < count {
            PartSpec::new(PartKind::Splitter, Cell::new(0, row), Dir::South)
        } else {
            PartSpec::new(belt, Cell::new(0, row), Dir::East)
        };
        canvas.put(share);
        let mut rack = PartSpec::new(PartKind::Store, Cell::new(1, row), Dir::East);
        if lead > 0 {
            rack.config = Config::Lead(lead);
        }
        canvas.put(rack);
        canvas.put(PartSpec::new(belt, Cell::new(1 + RACK, row), Dir::South));
    }
    Block::new(canvas, (0, ROW), &[(1 + RACK, ROW + count + 1, Dir::South)])
}

/// The way of [`yard::circuit`] on belts: whoever is on it goes first, whoever comes has to find a gap.
fn round(mut canvas: Canvas, belt: PartKind, bends: i16, when: When) -> Block {
    let path = yard::circuit((0, ROW), bends);
    let belts = ring::track(&path).into_iter().map(|track| PartSpec { kind: belt, ..track });
    canvas.extend(belts);
    let mut entry = PartSpec::new(belt, Cell::new(0, ROW), Dir::South);
    entry.config = Config::First(Some(sim::part::Side::Back));
    canvas.put(entry);
    let last = 2 * bends - 1;
    let exit = PartSpec::new(PartKind::Diverter, Cell::new(last, ROW), Dir::North);
    canvas.put(exit.with_rule(when.rule()));
    Block::new(canvas, (0, ROW), &[(last + 1, ROW, Dir::East)])
}
