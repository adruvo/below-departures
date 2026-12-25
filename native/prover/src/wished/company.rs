//! Who else is in the hall when somebody of a calendar makes a wish.

use std::collections::BTreeSet;

use sim::content::Content;
use sim::evening::deal::Dealt;

use super::Case;

/// Careers that are dealt to find every company.
const CAREERS: u64 = 300;

impl Case {
    /// Every company beside which this wish can be made when all went well, without those who sign on the same
    /// evening. Empty where no calendar is written yet.
    pub fn companies(&self, content: &Content) -> BTreeSet<Vec<String>> {
        let mut found = BTreeSet::new();
        let Some(calendar) = content.calendar.clone() else { return found };
        let tonight: BTreeSet<&String> = self.tonight.iter().collect();
        for choice in 0..2 {
            let airport = calendar.content(content, |evening| {
                evening.letter.people.get(choice).map(|person| person.id.as_str())
            });
            for seed in 0..CAREERS {
                let hand = calendar.deal(seed);
                let is_it = |dealt: &Dealt| {
                    let surprise = dealt.card.letter.contracts.is_empty().then_some(&dealt.card.id);
                    let mine: BTreeSet<&String> = dealt.letter.contracts.iter().collect();
                    mine == tonight && surprise == self.surprise.as_ref()
                };
                let Some(place) = hand.iter().position(is_it) else { continue };
                let companies = calendar.companies(&hand, &airport);
                let ids = companies[place].iter().map(|id| (*id).to_owned());
                let mut before: Vec<String> = ids.filter(|id| !tonight.contains(id)).collect();
                before.sort();
                found.insert(before);
            }
        }
        found
    }
}
