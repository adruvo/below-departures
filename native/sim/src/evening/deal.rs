//! Puts the hand of an airport in the order of one career. Pinned cards keep their place, the others are
//! drawn, and up to two cards of the reserve come for one of them. The same seed deals the same hand.

use std::collections::BTreeSet;

use crate::evening::{Calendar, Evening, Hands, Headline, Letter};
use crate::rng::Rng;

/// The number of this deal among the streams of chance.
const STREAM: u64 = 12;
/// Cards of the reserve that come at most.
const MOST_GUESTS: usize = 2;
/// In so many evenings in a row there are so many different headlines at least.
const SPAN: usize = 5;
const DIFFERENT: usize = 3;
/// Percent of the load of the goal that a day may have.
pub const ROOM: u32 = 105;

/// A card with the letter that comes with it.
#[derive(Clone, Copy, Debug)]
pub struct Dealt<'a> {
    pub card: &'a Evening,
    pub letter: &'a Letter,
}

impl Dealt<'_> {
    /// Two evenings with the same one feel the same.
    pub fn pattern(&self) -> (Headline, &[Hands]) {
        (self.card.headline, &self.card.hands)
    }
}

impl Calendar {
    /// The evenings of a career, in their order.
    pub fn deal(&self, seed: u64) -> Vec<Dealt<'_>> {
        let mut rng = Rng::stream(seed, &[STREAM]);
        let plain = |card| Dealt { card, letter: &card.letter };
        let all: Vec<Dealt> = self.evenings.iter().map(plain).collect();
        let guests = rng.below(MOST_GUESTS.min(self.reserve.len()) as u32 + 1) as usize;
        // With fewer guests there is always an order, see `Calendar::check`.
        for guests in (0..=guests).rev() {
            let mut hand = all.clone();
            let mut reserve: Vec<&Evening> = self.reserve.iter().collect();
            let mut free: Vec<usize> =
                (0..hand.len()).filter(|at| !hand[*at].card.pinned).collect();
            rng.shuffle(&mut reserve);
            rng.shuffle(&mut free);
            let mut places = free.clone();
            for card in reserve.iter().take(guests) {
                // A new part is news enough. A wish that nobody has tried on such a day may be out of reach.
                let is_tried = |at: &usize| {
                    let Dealt { card: other, letter } = hand[*at];
                    letter.parts.is_empty()
                        && (letter.wishes.is_empty() || card.beside.contains(&other.id))
                };
                if let Some(at) = places.iter().position(is_tried) {
                    hand[places.remove(at)].card = card;
                }
            }
            let mut loose: Vec<Dealt> = free.iter().map(|at| hand[*at]).collect();
            rng.shuffle(&mut loose);
            if let Some(hand) = arrange(&hand, &mut loose, &mut Vec::new()) {
                return hand;
            }
        }
        all
    }
}

/// Fills the places between the pinned cards, the first way that breaks no rule.
fn arrange<'a>(
    hand: &[Dealt<'a>],
    loose: &mut Vec<Dealt<'a>>,
    dealt: &mut Vec<Dealt<'a>>,
) -> Option<Vec<Dealt<'a>>> {
    let Some(place) = hand.get(dealt.len()) else { return Some(dealt.clone()) };
    // A guest stands on the place of whom it came for, so the card itself says whether it is pinned.
    let is_pinned = place.card.pinned;
    let choices = if is_pinned { 1 } else { loose.len() };
    for choice in 0..choices {
        let card = if is_pinned { *place } else { loose.remove(choice) };
        dealt.push(card);
        if ends_well(dealt)
            && let Some(done) = arrange(hand, loose, dealt)
        {
            return Some(done);
        }
        dealt.pop();
        if !is_pinned {
            loose.insert(choice, card);
        }
    }
    None
}

/// Whether the last evening may follow those before it.
pub fn ends_well(dealt: &[Dealt]) -> bool {
    let [before @ .., last] = dealt else { return true };
    if dealt.len() < last.letter.from {
        return false;
    }
    let neighbour = before.last().is_some_and(|other| other.card.headline == last.card.headline);
    let span = &dealt[dealt.len().saturating_sub(SPAN)..];
    let headlines: BTreeSet<Headline> = span.iter().map(|dealt| dealt.card.headline).collect();
    !neighbour && (span.len() < SPAN || headlines.len() >= DIFFERENT)
}

/// A headline with the same work for the hands comes at most twice in a career.
pub fn repeated(hands: &[&[Dealt]]) -> Vec<String> {
    let all: Vec<&Dealt> = hands.iter().copied().flatten().collect();
    let count = |dealt: &Dealt| all.iter().filter(|one| one.pattern() == dealt.pattern()).count();
    let often = all.iter().filter(|dealt| count(dealt) > 2);
    let names: BTreeSet<String> = often.map(|dealt| dealt.card.id.clone()).collect();
    names.into_iter().collect()
}
