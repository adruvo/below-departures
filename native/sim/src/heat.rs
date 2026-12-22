//! Where bags stand still, and which belts they use: the heat map and the tip of the night report.

use crate::grid::Cell;
use crate::layout::Layout;
use crate::line::Line;
use crate::network::Network;

/// Every line is looked at once in this many ticks, a tenth of the lines each tick.
pub const SAMPLE_TICKS: usize = 10;

#[derive(Clone, Debug, Default)]
pub struct Heat {
    /// Samples with a standing bag per cell, in grid order.
    pub cells: Vec<u32>,
    /// Bags that came onto a line, at the cell where it starts.
    pub passes: Vec<u32>,
}

impl Heat {
    pub fn new(layout: &Layout) -> Self {
        Self { cells: vec![0; layout.cell_count()], passes: vec![0; layout.cell_count()] }
    }

    pub fn reset(&mut self) {
        self.cells.fill(0);
        self.passes.fill(0);
    }

    /// A bag came onto `line`.
    pub fn count(&mut self, layout: &Layout, line: &Line) {
        if let Some(index) = layout.index(line.key().0) {
            self.passes[index] += 1;
        }
    }

    pub fn passes_of(&self, layout: &Layout, line: &Line) -> u32 {
        layout.index(line.key().0).map_or(0, |index| self.passes[index])
    }

    pub fn sample(&mut self, layout: &Layout, network: &Network, clock: u32) {
        let first = clock as usize % SAMPLE_TICKS;
        for id in network.order.iter().skip(first).step_by(SAMPLE_TICKS) {
            let line = network.line(*id);
            for (_, front) in line.fronts().take(line.standing) {
                if let Some(index) = layout.index(line.lane_at(front - 1).cell) {
                    self.cells[index] += 1;
                }
            }
        }
    }

    /// The cell where bags stood longest and the seconds they stood there, all bags summed.
    pub fn hottest(&self, layout: &Layout) -> Option<(Cell, u32)> {
        let (index, samples) = self
            .cells
            .iter()
            .enumerate()
            .max_by_key(|(index, value)| (**value, usize::MAX - index))?;
        let seconds = samples * SAMPLE_TICKS as u32 / crate::units::TICKS_PER_SECOND;
        (seconds > 0).then(|| (layout.cell_at(index), seconds))
    }
}
