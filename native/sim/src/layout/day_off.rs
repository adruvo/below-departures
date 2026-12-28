//! What stands still for one day by the calendar: ground behind tape and machines with a day off.

use crate::content::Airport;
use crate::grid::{Area, Cell};
use crate::part::PartKind;

use super::{Layout, Part};

#[derive(Clone, Debug, Default)]
pub(super) struct DayOff {
    /// By field, empty on a day without tape.
    taped: Vec<bool>,
    /// By field, empty while the floor is dry.
    damp: Vec<bool>,
    rests: Vec<PartKind>,
}

impl Layout {
    /// Puts up the tape of tomorrow and takes down that of today.
    pub(crate) fn take_a_day_off(&mut self, airport: &Airport) {
        self.day_off.taped = self.covered(&airport.tape);
        self.day_off.damp = self.covered(&airport.damp);
        self.day_off.rests.clone_from(&airport.rests);
    }

    /// By field whether one of the areas covers it, empty without any.
    fn covered(&self, areas: &[Area]) -> Vec<bool> {
        let mut fields = vec![false; if areas.is_empty() { 0 } else { self.ground.len() }];
        for index in areas.iter().flat_map(|area| area.cells()).filter_map(|cell| self.index(cell))
        {
            fields[index] = true;
        }
        fields
    }

    /// Nothing new is built here today. What stands here stands still.
    pub fn is_taped(&self, cell: Cell) -> bool {
        !self.day_off.taped.is_empty()
            && self.index(cell).is_some_and(|index| self.day_off.taped[index])
    }

    /// Whether water stands here. Belts do not mind.
    pub fn is_damp(&self, cell: Cell) -> bool {
        !self.day_off.damp.is_empty()
            && self.index(cell).is_some_and(|index| self.day_off.damp[index])
    }

    /// Whether the part on a cell keeps bags and stands in the water.
    pub(crate) fn is_soaked(&self, cell: Cell) -> bool {
        self.part_at(cell).is_some_and(|part| {
            part.spec.kind.is_store() && part.spec.cells().any(|cell| self.is_damp(cell))
        })
    }

    /// Whether every machine runs today.
    pub(crate) fn is_all_running(&self) -> bool {
        self.day_off.taped.is_empty()
            && self.day_off.rests.is_empty()
            && self.day_off.damp.is_empty()
    }

    /// Whether the part on a cell stands still for the whole day.
    pub fn is_still(&self, cell: Cell) -> bool {
        if self.is_all_running() {
            return false;
        }
        let rests = |part: &Part| {
            self.day_off.rests.contains(&part.spec.kind)
                || part.spec.cells().any(|cell| self.is_taped(cell))
        };
        self.is_soaked(cell) || self.part_at(cell).is_some_and(rests)
    }
}
