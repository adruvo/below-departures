//! Where bags stand still: the heat map of the night report and the live overlay.

use crate::grid::Cell;
use crate::layout::Layout;
use crate::network::Network;

/// Every line is looked at once in this many ticks, a tenth of the lines each tick.
pub const SAMPLE_TICKS: usize = 10;

#[derive(Clone, Debug, Default)]
pub struct Heat {
    /// Samples with a standing bag per cell, in grid order.
    pub cells: Vec<u32>,
}

impl Heat {
    pub fn new(layout: &Layout) -> Self {
        let (width, height) = layout.size();
        Self { cells: vec![0; width as usize * height as usize] }
    }

    pub fn reset(&mut self) {
        self.cells.fill(0);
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
        let width = layout.size().0 as usize;
        let cell = Cell::new((index % width) as i16, (index / width) as i16);
        let seconds = samples * SAMPLE_TICKS as u32 / crate::units::TICKS_PER_SECOND;
        (seconds > 0).then_some((cell, seconds))
    }
}
