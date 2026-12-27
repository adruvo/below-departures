//! The way a hand went over the floor: a belt goes exactly where the pointer went. Only what no hand means is
//! put right: a trembling one field wide, and the many small steps of a slanting line.

use crate::grid::{Cell, Dir};

use super::route;

/// So many single steps to the same side, evenly spread, are a slanting line and no staircase.
const STEPS: usize = 3;

/// Fields one after the other in the same direction.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
struct Leg {
    dir: Dir,
    length: usize,
}

/// The fields of a belt for a drag that was seen at `samples`. `turned` puts the last bend on the other
/// side. Fields the hand did not touch are only used where `is_free` has nothing against them.
pub fn follow(samples: &[Cell], turned: bool, is_free: impl Fn(Cell) -> bool) -> Vec<Cell> {
    let trail = walk(samples);
    let Some(start) = trail.first().copied() else { return trail };
    let mut legs = legs_of(&trail);
    steady(&mut legs);
    let is_open = |legs: &[Leg]| {
        fields(start, legs).into_iter().all(|cell| trail.contains(&cell) || is_free(cell))
    };
    straighten(&mut legs, is_open);
    if let (true, [.., one, other]) = (turned, legs.as_mut_slice()) {
        std::mem::swap(one, other);
    }
    let mut cells = vec![start];
    fields(start, &legs).into_iter().skip(1).for_each(|cell| step(&mut cells, cell));
    cells
}

/// Goes on to a cell next to the last one. Back on its own way it forgets the detour.
fn step(cells: &mut Vec<Cell>, cell: Cell) {
    match cells.iter().position(|old| *old == cell) {
        Some(at) => cells.truncate(at + 1),
        None => cells.push(cell),
    }
}

/// Every field between the samples, on the floor of the first one. A hand that is quicker than the picture
/// skips fields: it went on as before and turned at the end.
fn walk(samples: &[Cell]) -> Vec<Cell> {
    let mut trail: Vec<Cell> = samples.iter().take(1).copied().collect();
    let Some(first) = trail.first().copied() else { return trail };
    for goal in samples.iter().filter(|cell| cell.is_upstairs() == first.is_upstairs()) {
        let at = trail[trail.len() - 1];
        let came = trail.len().checked_sub(2).and_then(|before| trail[before].dir_to(at));
        let is_wide = at.x.abs_diff(goal.x) >= at.y.abs_diff(goal.y);
        let across_first = came.map_or(is_wide, |came| matches!(came, Dir::East | Dir::West));
        for cell in route(at, *goal, across_first).into_iter().skip(1) {
            step(&mut trail, cell);
        }
    }
    trail
}

fn legs_of(trail: &[Cell]) -> Vec<Leg> {
    let mut legs: Vec<Leg> = Vec::new();
    for dir in trail.windows(2).filter_map(|pair| pair[0].dir_to(pair[1])) {
        push(&mut legs, Leg { dir, length: 1 });
    }
    legs
}

fn push(legs: &mut Vec<Leg>, leg: Leg) {
    match legs.last_mut() {
        Some(last) if last.dir == leg.dir => last.length += leg.length,
        _ => legs.push(leg),
    }
}

fn fields(start: Cell, legs: &[Leg]) -> Vec<Cell> {
    let mut cells = vec![start];
    for leg in legs {
        for _ in 0..leg.length {
            cells.push(cells[cells.len() - 1].step(leg.dir));
        }
    }
    cells
}

/// A step aside, one on, and back: there is no room for anything to go around.
fn steady(legs: &mut Vec<Leg>) {
    let is_tremble = |five: &[Leg]| {
        let [before, aside, on, back, after] = five else { return false };
        let is_short = aside.length == 1 && on.length == 1 && back.length == 1;
        is_short && before.dir == on.dir && on.dir == after.dir && aside.dir == back.dir.back()
    };
    while let Some(at) = legs.windows(5).position(is_tremble) {
        let length = legs[at].length + 1 + legs[at + 4].length;
        legs.splice(at..at + 5, [Leg { length, ..legs[at] }]);
    }
}

/// A slanting line gets one bend.
fn straighten(legs: &mut Vec<Leg>, is_open: impl Fn(&[Leg]) -> bool) {
    let mut at = 0;
    while at < legs.len() {
        let mut count = slant_at(&legs[at..]);
        // The last stretch before the hand let go is part of it.
        if count > 0
            && at + count + 1 == legs.len()
            && legs[at + count].length <= legs[at + 1].length
        {
            count += 1;
        }
        if count > 0 {
            let run = &legs[at..at + count];
            let sum =
                |dir: Dir| run.iter().filter(|leg| leg.dir == dir).map(|leg| leg.length).sum();
            let (aside, on) = (run[0].dir, run[1].dir);
            // One that begins with the drag goes on first as the hand did.
            let is_first = at == 0 && run[1].length == 1;
            let aside = Leg { dir: aside, length: sum(aside) };
            let on = Leg { dir: on, length: sum(on) };
            let mut new: Vec<Leg> = legs[..at].to_vec();
            let bend = if is_first { [aside, on] } else { [on, aside] };
            bend.into_iter().chain(legs[at + count..].iter().copied()).for_each(|leg| {
                push(&mut new, leg);
            });
            if is_open(&new) {
                *legs = new;
            }
        }
        at += count.max(1);
    }
}

/// How many legs from here on are one slanting line: single steps aside with even stretches between them.
fn slant_at(legs: &[Leg]) -> usize {
    let [aside, on, ..] = legs else { return 0 };
    let is_step = |leg: &Leg| leg.length == 1 && leg.dir == aside.dir;
    let is_even = |leg: &Leg| leg.dir == on.dir && leg.length.abs_diff(on.length) <= 1;
    let is_next = |(index, leg): &(usize, &Leg)| {
        if index.is_multiple_of(2) { is_step(leg) } else { is_even(leg) }
    };
    let count = legs.iter().enumerate().take_while(is_next).count();
    // It ends with a step aside.
    let count = count - usize::from(count.is_multiple_of(2) && count > 0);
    if count.div_ceil(2) >= STEPS { count } else { 0 }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn cells(of: &[(i16, i16)]) -> Vec<Cell> {
        of.iter().map(|(x, y)| Cell::new(*x, *y)).collect()
    }

    /// Only the ends and the corners of the way for a drag.
    fn corners_on(
        drag: &[(i16, i16)],
        turned: bool,
        is_free: impl Fn(Cell) -> bool,
    ) -> Vec<(i16, i16)> {
        let way = follow(&cells(drag), turned, is_free);
        let is_corner = |index: &usize| {
            let around = (index.checked_sub(1).map(|at| way[at]), way.get(index + 1));
            let (Some(before), Some(after)) = around else { return true };
            before.dir_to(way[*index]) != way[*index].dir_to(*after)
        };
        (0..way.len()).filter(is_corner).map(|index| (way[index].x, way[index].y)).collect()
    }

    fn corners(drag: &[(i16, i16)], turned: bool) -> Vec<(i16, i16)> {
        corners_on(drag, turned, |_| true)
    }

    #[test]
    fn a_straight_or_slanting_drag_has_one_bend_at_most() {
        assert_eq!(corners(&[], false), []);
        assert_eq!(corners(&[(2, 2)], false), [(2, 2)]);
        assert_eq!(corners(&[(2, 2), (9, 2)], false), [(2, 2), (9, 2)]);
        let slant = [(2, 2), (3, 2), (22, 6)];
        assert_eq!(corners(&slant, false), [(2, 2), (22, 2), (22, 6)]);
        assert_eq!(corners(&slant, true), [(2, 2), (2, 6), (22, 6)]);
        // Field after field, as a slow hand draws it.
        let steps: Vec<(i16, i16)> = (0..=16).map(|x| (2 + x, 2 + (x + 2) / 4)).collect();
        assert_eq!(corners(&steps, false), [(2, 2), (18, 2), (18, 6)]);
        // A hand that trembles.
        let trembling = [(2, 2), (6, 2), (7, 3), (8, 2), (12, 2), (12, 9)];
        assert_eq!(corners(&trembling, false), [(2, 2), (12, 2), (12, 9)]);
    }

    #[test]
    fn a_slanting_line_stays_where_its_corner_is_not_free() {
        let steps = [(2, 2), (3, 2), (3, 3), (4, 3), (4, 4), (5, 4), (5, 5), (6, 5)];
        assert_eq!(corners(&steps, false), [(2, 2), (6, 2), (6, 5)]);
        assert_eq!(corners_on(&steps, false, |cell| cell != Cell::new(6, 3)), steps);
    }

    #[test]
    fn a_snake_stays_a_snake() {
        let snake = [(1, 1), (9, 1), (9, 5), (3, 5), (3, 9), (12, 9), (12, 12), (4, 12)];
        assert_eq!(corners(&snake, false), snake);
        // Rows side by side, too.
        let narrow = [(1, 1), (9, 1), (9, 2), (2, 2), (2, 3), (9, 3)];
        assert_eq!(corners(&narrow, false), narrow);
    }

    /// Down, along, up again, and all the other shapes: whatever the legs and however short they are.
    #[test]
    fn every_drawn_corner_stays() {
        let lengths = [1, 2, 3, 7];
        for first in lengths {
            for along in lengths.into_iter().filter(|along| *along > 1) {
                for last in lengths {
                    let ends = [(first, last), (first, -last), (-first, last), (-first, -last)];
                    for (down, back) in ends {
                        let shape = [(20, 20), (20, 20 + down), (20 + along, 20 + down)];
                        let shape = [&shape[..], &[(20 + along, 20 + down + back)]].concat();
                        assert_eq!(corners(&shape, false), shape);
                        let lying: Vec<_> = shape.iter().map(|(x, y)| (*y, *x)).collect();
                        assert_eq!(corners(&lying, false), lying);
                    }
                }
            }
        }
        // Around a pillar of one field, there and on.
        let around = [(1, 5), (4, 5), (4, 6), (6, 6), (6, 5), (9, 5)];
        assert_eq!(corners(&around, false), around);
        let stairs = [(1, 1), (4, 1), (4, 2), (5, 2), (5, 6)];
        assert_eq!(corners(&stairs, false), stairs);
    }

    #[test]
    fn going_back_takes_the_way_back() {
        assert_eq!(corners(&[(1, 1), (9, 1), (9, 5), (9, 1), (6, 1)], false), [(1, 1), (6, 1)]);
    }
}
