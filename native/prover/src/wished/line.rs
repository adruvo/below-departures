//! Leads the bags of a wish through their pieces, on a floor where the machine of all others stands already.

use sim::grid::{Cell, Dir};
use sim::part::{Config, PartKind, PartSpec, Side};
use sim::rule::Rule;
use sim::world::World;

use super::block::{self, Block, Piece};
use super::floor::{Floor, Goals, Step, Way};
use super::ground::{HEAD, Strip};
use super::recipe::{First, Line, Recipe, Stage};

/// Places looked at for a piece before the bot gives up.
const SPOTS: usize = 40;
/// So many good places are left alone for each step of [`Taste::skip`].
const APART: usize = 5;
/// Fields from a hall to the first sign: a reader is in between.
const FIRST_SIGN: i16 = 2;

/// What the bot may vary when the first plan does not work.
#[derive(Clone, Copy, Debug, Default)]
pub(super) struct Taste {
    /// Good places for the first piece that are left alone.
    pub skip: usize,
    /// The wishful leave to the left of their hall.
    pub left: bool,
    /// Pieces stand near the gate and not near the hall.
    pub late: bool,
}

struct Pen<'a> {
    floor: Floor<'a>,
    at: Step,
    belt: PartKind,
    taste: Taste,
    /// Belts in front of the first piece: whoever joins here has the whole way before them.
    upstream: Vec<Cell>,
    has_piece: bool,
}

/// The whole plan: `others` and the ways of `recipe`. The machine of the others begins behind `strip`,
/// `is_shared` says whether some of them come out of a hall too.
pub(super) fn draw(
    world: &World,
    (strip, others): (Strip, &[PartSpec]),
    recipe: &Recipe,
    is_shared: &dyn Fn(usize) -> bool,
    taste: Taste,
) -> Option<Vec<PartSpec>> {
    let mut floor = Floor::new(world, strip.put_back(others));
    let airport = &world.content.airport;
    let belt = recipe.lines.first()?.belt;
    for (hall, _) in airport.sources.iter().enumerate().filter(|(hall, _)| is_shared(*hall)) {
        floor.put(strip.bridge(&airport.sources[hall], belt));
    }
    // Halls first: their signs stand where nothing else can.
    let mut starts = Vec::new();
    for (index, line) in recipe.lines.iter().enumerate() {
        let (before, after) = recipe.lines.split_at(index);
        let is_same = |other: &&Line| other.source == line.source;
        let hall = &airport.sources[line.source];
        let turn = before.iter().filter(is_same).count() as i16;
        if turn == 0 {
            let first = hall.cell.step(hall.dir);
            floor.put([PartSpec::new(PartKind::Reader, first, hall.dir)]);
        }
        let next = hall.cell.offset(hall.dir, FIRST_SIGN + turn);
        if !is_shared(line.source) && after[1..].iter().find(is_same).is_none() {
            starts.push((next, hall.dir));
            continue;
        }
        let sign = PartSpec::new(PartKind::Diverter, next, hall.dir).mirrored(taste.left);
        floor.put([sign.with_rule(Rule::flights(vec![line.flight]))]);
        let side = if taste.left { hall.dir.left() } else { hall.dir.right() };
        starts.push((next.step(side), side));
    }
    for (line, start) in recipe.lines.iter().zip(starts) {
        let goals = gate(&floor, world.flights.get(line.flight).stand);
        let mut pen = Pen {
            floor,
            at: start,
            belt: line.belt,
            taste,
            upstream: Vec::new(),
            has_piece: false,
        };
        pen.lead(&line.stages, &goals)?;
        for transfer in &airport.flights[usize::from(line.flight)].transfers {
            pen.join(usize::from(transfer.source))?;
        }
        floor = pen.floor;
    }
    let place = floor.canvas.finish();
    let is_for_sale = |part: &PartSpec| world.books.parts.contains(&part.kind);
    place.iter().all(is_for_sale).then_some(place)
}

/// The machine of everybody, `place`, with a detour in front of it: whatever comes out of these halls goes
/// through `stages` first. The machine begins behind `strip`.
pub(super) fn detour(
    world: &World,
    (strip, place): (Strip, &[PartSpec]),
    halls: &[usize],
    stages: &[Stage],
    taste: Taste,
) -> Option<Vec<PartSpec>> {
    let mut floor = Floor::new(world, strip.put_back(place));
    let fast = [PartKind::ExpressBelt, PartKind::FastBelt];
    let belt = fast.into_iter().find(|belt| world.books.parts.contains(belt));
    for hall in halls {
        let hall = &world.content.airport.sources[*hall];
        let machine = Goals::from([(hall.cell.offset(hall.dir, HEAD + 1), vec![hall.dir])]);
        let mut pen = Pen {
            floor,
            at: (hall.cell.step(hall.dir), hall.dir),
            belt: belt.unwrap_or(PartKind::Belt),
            taste,
            upstream: Vec::new(),
            has_piece: false,
        };
        pen.lead(stages, &machine)?;
        floor = pen.floor;
    }
    Some(floor.canvas.finish())
}

/// Where a way to a gate may end: at the gate, or beside the last belt of those who leave from there too.
fn gate(floor: &Floor, stand: u8) -> Goals {
    let opening = &floor.world.content.airport.stands[usize::from(stand)];
    let last = opening.cell.step(opening.dir.back());
    match floor.canvas.at(last) {
        Some(belt) if belt.kind.is_belt() && belt.dir == opening.dir => {
            let sides = vec![opening.dir.left(), opening.dir.right()];
            Goals::from([(last, sides)])
        }
        _ => Goals::from([(opening.cell, vec![opening.dir])]),
    }
}

fn far(one: Cell, two: Cell) -> i32 {
    let (one, two) = (one.downstairs(), two.downstairs());
    i32::from((one.x - two.x).abs()) + i32::from((one.y - two.y).abs())
}

impl Pen<'_> {
    /// Through all pieces and to one of the goals. Says in which direction bags arrive there.
    fn lead(&mut self, stages: &[Stage], goals: &Goals) -> Option<Dir> {
        for stage in stages {
            match stage {
                Stage::Over => self.over(goals)?,
                Stage::Through(piece) => self.through(*piece, goals, &|_, _| true)?,
                Stage::Warm(piece) => self.through(*piece, goals, &is_warm)?,
                Stage::OverIn(piece) => self.through(*piece, goals, &has_window)?,
                Stage::Part { by, right, on, first } => {
                    return self.part(by.as_ref(), [right, on], *first, goals);
                }
            }
        }
        let way = self.floor.way(self.at, goals)?;
        self.go(&way);
        way.arrives()
    }

    fn go(&mut self, way: &Way) {
        if !self.has_piece {
            self.upstream.extend(way.cells());
        }
        self.floor.lay(self.belt, way);
    }

    /// Over the window that costs the least way.
    fn over(&mut self, goals: &Goals) -> Option<()> {
        let glass = self.floor.world.content.airport.glass.clone();
        let mut found: Vec<(usize, Way, Step)> = Vec::new();
        for cell in glass.into_iter().filter(|cell| self.floor.is_free(*cell)) {
            let any = Goals::from([(cell, Dir::ALL.to_vec())]);
            let Some(way) = self.floor.way(self.at, &any) else { continue };
            let Some(dir) = way.arrives() else { continue };
            let mut then = self.floor.clone();
            then.lay(self.belt, &way);
            let Some(on) = then.way((cell, dir), goals) else { continue };
            found.push((way.cells().count() + on.cells().count(), way, (cell, dir)));
        }
        found.sort_by_key(|(length, _, step)| (*length, step.0));
        let index = self.taste.skip.min(found.len().checked_sub(1)?);
        let (_, way, step) = found.swap_remove(index);
        self.go(&way);
        self.at = step;
        self.has_piece = true;
        Some(())
    }

    /// Places for a piece on the floor where the bags are, those with the shortest way first.
    fn spots(&self, block: &Block, goals: &Goals) -> Vec<Block> {
        let goal = goals.keys().next().copied().unwrap_or_default();
        let mut spots: Vec<(i32, Block)> = Vec::new();
        let cells = all_cells(self.floor.world, self.at.0.is_upstairs());
        for cell in cells.filter(|cell| self.floor.is_free(*cell) || *cell == self.at.0) {
            for turns in 0..Dir::ALL.len() {
                let there = block.at(cell, turns);
                if cell == self.at.0 && there.entry.1 != self.at.1 {
                    continue;
                }
                let (to, on) = (far(self.at.0, cell), far(there.outs[0].0, goal));
                let score = if self.taste.late { to + 3 * on } else { 3 * to + on };
                spots.push((score, there));
            }
        }
        spots.sort_by_key(|(score, block)| (*score, block.entry.0, block.entry.1.index()));
        spots.into_iter().map(|(_, block)| block).collect()
    }

    /// Puts a piece where a way leads to it and on from it.
    fn through(
        &mut self,
        piece: Piece,
        goals: &Goals,
        is_fine: &dyn Fn(&Floor, &Block) -> bool,
    ) -> Option<()> {
        let block = block::draw(self.floor.world, piece, self.belt);
        let mut skip = if self.has_piece { 0 } else { self.taste.skip * APART };
        let start = self.at.0;
        let fits = |spot: &Block| {
            // Where the bags are now nothing else can stand than the way in.
            let covers = spot.parts.iter().any(|part| part.cells().any(|cell| cell == start));
            (!covers || spot.entry.0 == start)
                && self.floor.has_room_for(&spot.parts, &spot.outs, start)
                && is_fine(&self.floor, spot)
        };
        let spots = self.spots(&block, goals);
        let mut chosen = None;
        for spot in spots.into_iter().filter(fits).take(SPOTS + skip) {
            let mut there = self.floor.clone();
            there.put(spot.parts.iter().cloned());
            let entry = Goals::from([(spot.entry.0, vec![spot.entry.1])]);
            let Some(way) = there.way(self.at, &entry) else { continue };
            there.lay(self.belt, &way);
            let is_open = |out: &Step| there.is_empty(out.0) || goals.contains_key(&out.0);
            if !spot.outs.iter().all(is_open) || !leads_on(&there, spot.outs[0], goals) {
                continue;
            }
            chosen = Some((there, way, spot.outs[0]));
            if skip == 0 {
                break;
            }
            skip -= 1;
        }
        let (floor, way, out) = chosen?;
        if !self.has_piece {
            self.upstream.extend(way.cells());
        }
        (self.floor, self.at, self.has_piece) = (floor, out, true);
        Some(())
    }

    /// Two ways that come together in front of the goal.
    fn part(
        &mut self,
        by: Option<&Rule>,
        [right, on]: [&[Stage]; 2],
        first: First,
        goals: &Goals,
    ) -> Option<Dir> {
        let kind = if by.is_some() { Piece::Door } else { Piece::Fork };
        self.through(kind, goals, &|_, _| true)?;
        let straight = self.at;
        let door = straight.0.step(straight.1.back());
        if let Some(rule) = by {
            let part = self.floor.canvas.at(door)?.clone();
            self.floor.put([part.with_rule(rule.clone())]);
        }
        let (meeting, arrives) = self.meet(goals)?;
        self.lead(on, &Goals::from([(meeting.0, vec![meeting.1])]))?;
        self.at = (door.step(straight.1.right()), straight.1.right());
        let sides = vec![meeting.1.left(), meeting.1.right()];
        let came = self.lead(right, &Goals::from([(meeting.0, sides)]))?;
        let side = if came == meeting.1.right() { Side::Left } else { Side::Right };
        let config = match first {
            First::Turns => Config::None,
            First::On => Config::First(Some(Side::Back)),
            First::Right => Config::First(Some(side)),
        };
        self.floor.put([PartSpec { config, ..PartSpec::new(self.belt, meeting.0, meeting.1) }]);
        Some(arrives)
    }

    /// A belt near the goal with room behind it and beside it, and the way on from there.
    fn meet(&mut self, goals: &Goals) -> Option<(Step, Dir)> {
        let goal = *goals.keys().next()?;
        let is_open = |cell: Cell| self.floor.is_free(cell);
        let mut spots: Vec<Step> = Vec::new();
        for cell in all_cells(self.floor.world, goal.is_upstairs()).filter(|cell| is_open(*cell)) {
            for dir in Dir::ALL {
                let sides = is_open(cell.step(dir.left())) || is_open(cell.step(dir.right()));
                if is_open(cell.step(dir.back())) && sides {
                    spots.push((cell, dir));
                }
            }
        }
        spots.sort_by_key(|(cell, dir)| (far(*cell, goal), *cell, dir.index()));
        for (cell, dir) in spots.into_iter().take(SPOTS) {
            let mut there = self.floor.clone();
            there.put([PartSpec::new(self.belt, cell, dir)]);
            let out = (cell.step(dir), dir);
            let Some(way) = there.way(out, goals) else { continue };
            there.lay(self.belt, &way);
            self.floor = there;
            return Some(((cell, dir), way.arrives()?));
        }
        None
    }

    /// Bags of connecting passengers come out of an opening of their own and join the others before
    /// the first piece.
    fn join(&mut self, source: usize) -> Option<()> {
        let hatch = &self.floor.world.content.airport.sources[source];
        let (first, dir) = (hatch.cell.step(hatch.dir), hatch.dir);
        if !self.floor.is_free(first) {
            return None;
        }
        self.floor.put([PartSpec::new(PartKind::Reader, first, dir)]);
        let mut goals = Goals::new();
        for cell in &self.upstream {
            let Some(belt) = self.floor.canvas.at(*cell).filter(|part| part.kind.is_belt()) else {
                continue;
            };
            goals.insert(*cell, vec![belt.dir.left(), belt.dir.right()]);
        }
        let way = self.floor.way((first.step(dir), dir), &goals)?;
        self.floor.lay(self.belt, &way);
        Some(())
    }
}

/// Whoever is upstairs still has a way down to find.
fn leads_on(there: &Floor, out: Step, goals: &Goals) -> bool {
    let is_there = goals.keys().any(|goal| goal.is_upstairs() == out.0.is_upstairs());
    !is_there || there.way(out, goals).is_some()
}

fn is_warm(floor: &Floor, block: &Block) -> bool {
    let racks = block.parts.iter().filter(|part| part.kind.is_store());
    racks.flat_map(PartSpec::cells).all(|cell| floor.world.layout.is_warm(cell))
}

fn has_window(floor: &Floor, block: &Block) -> bool {
    let glass = &floor.world.content.airport.glass;
    block.parts.iter().any(|part| glass.contains(&part.cell))
}

/// All fields of one of the floors.
fn all_cells(world: &World, is_upstairs: bool) -> impl Iterator<Item = Cell> + use<> {
    let (width, height) = world.layout.size();
    let all = (0..height).flat_map(move |y| (0..width).map(move |x| Cell::new(x, y)));
    all.map(move |cell| if is_upstairs { cell.other_floor() } else { cell })
}
