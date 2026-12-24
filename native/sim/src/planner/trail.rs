//! The way a hand went over the floor, straightened: a belt that goes where the pointer went, with a
//! corner where the hand meant one, and without its trembling.

use crate::grid::{Cell, Dir};

use super::route;

/// Fields that somebody went straight on for before it counts as a leg of its own. The steps of a
/// slanting line are shorter.
const LEG: usize = 3;

/// The fields of a belt for a drag that was seen at `samples`. A slanting drag gets one bend, and
/// `turned` puts the last bend on the other side.
pub fn follow(samples: &[Cell], turned: bool) -> Vec<Cell> {
    let trail = walk(samples);
    let knots = knots(&trail);
    let mut cells: Vec<Cell> = trail.iter().take(1).copied().collect();
    for (index, pair) in knots.windows(2).enumerate() {
        let is_last = index + 2 == knots.len();
        let across_first = is_across_first(&trail[pair[0]..=pair[1]]) != (is_last && turned);
        for cell in route(trail[pair[0]], trail[pair[1]], across_first) {
            step(&mut cells, cell);
        }
    }
    cells
}

/// Goes on to a cell next to the last one. Back on its own way it forgets the detour.
fn step(cells: &mut Vec<Cell>, cell: Cell) {
    match cells.iter().position(|old| *old == cell) {
        Some(at) => cells.truncate(at + 1),
        None => cells.push(cell),
    }
}

/// Every field between the samples, on the floor of the first one.
fn walk(samples: &[Cell]) -> Vec<Cell> {
    let mut trail: Vec<Cell> = samples.iter().take(1).copied().collect();
    let Some(first) = trail.first().copied() else { return trail };
    for goal in samples.iter().filter(|cell| cell.is_upstairs() == first.is_upstairs()) {
        let mut at = trail[trail.len() - 1];
        let (wide, high) = (at.x.abs_diff(goal.x).max(1), at.y.abs_diff(goal.y).max(1));
        while at != *goal {
            let (dx, dy) = (at.x.abs_diff(goal.x), at.y.abs_diff(goal.y));
            // The leg with the larger rest of its way goes on.
            let is_across = u32::from(dx) * u32::from(high) >= u32::from(dy) * u32::from(wide);
            at = at.step(match (is_across, goal.x > at.x, goal.y > at.y) {
                (true, true, _) => Dir::East,
                (true, false, _) => Dir::West,
                (false, _, true) => Dir::South,
                (false, _, false) => Dir::North,
            });
            step(&mut trail, at);
        }
    }
    trail
}

/// Where the first and the last field are, and between them the places where one leg ended and one
/// into another direction began.
fn knots(trail: &[Cell]) -> Vec<usize> {
    let mut knots = vec![0];
    let mut last: Option<Dir> = None;
    let mut start = 0;
    while start + 1 < trail.len() {
        let dir = trail[start].dir_to(trail[start + 1]);
        let ahead = trail[start..].windows(2);
        let length = ahead.take_while(|pair| pair[0].dir_to(pair[1]) == dir).count();
        if length >= LEG {
            if last.is_some() && last != dir {
                knots.push(start);
            }
            last = dir;
        }
        start += length.max(1);
    }
    if trail.len() > 1 {
        knots.push(trail.len() - 1);
    }
    knots
}

/// Whether the way from the first to the last field went across before it went up or down.
fn is_across_first(trail: &[Cell]) -> bool {
    let (from, to) = (trail[0], trail[trail.len() - 1]);
    let away = |corner: Cell| -> u32 {
        let far = |cell: &Cell| {
            u32::from(cell.x.abs_diff(corner.x)) + u32::from(cell.y.abs_diff(corner.y))
        };
        trail.iter().map(far).min().unwrap_or(0)
    };
    let (across, down) = (away(Cell::new(to.x, from.y)), away(Cell::new(from.x, to.y)));
    if across == down { trail[1].x != from.x } else { across < down }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn cells(of: &[(i16, i16)]) -> Vec<Cell> {
        of.iter().map(|(x, y)| Cell::new(*x, *y)).collect()
    }

    /// Only the ends and the corners of the way for a drag.
    fn corners(drag: &[(i16, i16)], turned: bool) -> Vec<(i16, i16)> {
        let way = follow(&cells(drag), turned);
        let is_corner = |index: &usize| {
            let around = (index.checked_sub(1).map(|at| way[at]), way.get(index + 1));
            let (Some(before), Some(after)) = around else { return true };
            before.dir_to(way[*index]) != way[*index].dir_to(*after)
        };
        (0..way.len()).filter(is_corner).map(|index| (way[index].x, way[index].y)).collect()
    }

    #[test]
    fn a_straight_or_slanting_drag_has_one_bend_at_most() {
        assert_eq!(corners(&[], false), []);
        assert_eq!(corners(&[(2, 2)], false), [(2, 2)]);
        assert_eq!(corners(&[(2, 2), (9, 2)], false), [(2, 2), (9, 2)]);
        let slant = [(2, 2), (3, 2), (22, 6)];
        assert_eq!(corners(&slant, false), [(2, 2), (22, 2), (22, 6)]);
        assert_eq!(corners(&slant, true), [(2, 2), (2, 6), (22, 6)]);
        // A hand that trembles.
        let trembling = [(2, 2), (6, 2), (7, 3), (8, 2), (12, 2), (12, 9)];
        assert_eq!(corners(&trembling, false), [(2, 2), (12, 2), (12, 9)]);
    }

    #[test]
    fn a_snake_stays_a_snake() {
        let snake = [(1, 1), (9, 1), (9, 5), (3, 5), (3, 9), (12, 9), (12, 12), (4, 12)];
        assert_eq!(corners(&snake, false), snake);
        // Rows side by side, too.
        let narrow = [(1, 1), (9, 1), (9, 2), (2, 2), (2, 3), (9, 3)];
        assert_eq!(corners(&narrow, false), narrow);
    }

    #[test]
    fn going_back_takes_the_way_back() {
        assert_eq!(corners(&[(1, 1), (9, 1), (9, 5), (9, 1), (6, 1)], false), [(1, 1), (6, 1)]);
    }
}
