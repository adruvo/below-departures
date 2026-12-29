//! Parts the player may build, and the stamps that open more of them.

use std::collections::BTreeSet;

use crate::bag::Nature;
use crate::books::{Books, OFFERS};
use crate::command::CommandError;
use crate::content::Content;
use crate::part::PartKind;
use crate::rng::Rng;

impl Books {
    /// Every kind of part the player may build.
    pub(crate) fn parts_for_sale(&self, content: &Content) -> BTreeSet<PartKind> {
        let airport = &content.airport;
        let unlocked = self.groups.iter().filter_map(|group| airport.unlocks.get(*group));
        let works = self.works.iter().filter_map(|id| content.work(id));
        let mut parts: BTreeSet<PartKind> = airport.parts.iter().copied().collect();
        parts.extend(unlocked.flat_map(|unlock| &unlock.parts));
        parts.extend(works.flat_map(|work| work.gives.parts()));
        parts
    }

    /// Whether the rule of such a bag can be broken here, with the parts the player has.
    pub fn can_go_wrong(&self, content: &Content, nature: Nature) -> bool {
        let has = |kind: PartKind| self.parts.contains(&kind);
        match nature {
            Nature::Plain | Nature::Bulky => false,
            Nature::Long => has(PartKind::ExpressBelt) || has(PartKind::SorterTrack),
            Nature::Wide => has(PartKind::Store),
            Nature::Fragile => has(PartKind::SorterExit) || has(PartKind::Spiral),
            Nature::Alive => content.airport.cold,
            Nature::Sealed => content.airport.security,
            Nature::Soft => has(PartKind::Diverter),
        }
    }

    /// Unlock groups on offer: the same three until one is taken.
    pub fn choices(&self, content: &Content, seed: u64) -> Vec<usize> {
        let mut open: Vec<usize> = (0..content.airport.unlocks.len())
            .filter(|group| !self.groups.contains(group))
            .collect();
        Rng::stream(seed, &[3, self.groups.len() as u64]).shuffle(&mut open);
        open.truncate(OFFERS);
        open.sort_unstable();
        open
    }

    pub fn unlock(
        &mut self,
        content: &Content,
        seed: u64,
        group: usize,
    ) -> Result<(), CommandError> {
        if self.stamps == 0 || !self.choices(content, seed).contains(&group) {
            return Err(CommandError::NotOffered);
        }
        self.stamps -= 1;
        self.learn(content, group);
        Ok(())
    }

    /// Somebody brings a part along, without a stamp. Whoever has it already gets the stamp instead.
    pub(crate) fn receive(&mut self, content: &Content, part: PartKind) {
        let group = content.airport.unlocks.iter().position(|unlock| unlock.parts.contains(&part));
        match group.filter(|group| !self.groups.contains(group)) {
            Some(group) => self.learn(content, group),
            None => self.stamps += 1,
        }
    }

    fn learn(&mut self, content: &Content, group: usize) {
        self.groups.push(group);
        self.parts.extend(&content.airport.unlocks[group].parts);
    }
}
