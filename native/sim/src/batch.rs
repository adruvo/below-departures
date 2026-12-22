//! Rows of numbers for one MultiMesh, one row per thing to draw.
//!
//! The graphics card wants a buffer of a fixed size and only draws the first rows of it. Another
//! size means a new buffer there, so the room follows the need in big steps, up and down.

/// Transform (12), color (4) and custom data (4).
pub const FLOATS: usize = 20;
/// Room is made for this many rows at once.
const STEP: usize = 256;
/// Room for one more in so many. All of it is sent along every time, so it is little.
const SPARE: usize = 16;
/// Room is given back when less than this share of it is in use.
const LEAST_USE: usize = 4;

#[derive(Clone, Debug, Default)]
pub struct Batch {
    data: Vec<f32>,
    count: usize,
    room: usize,
}

impl Batch {
    /// How many rows are to be drawn.
    pub fn count(&self) -> usize {
        self.count
    }

    /// The rows to be drawn.
    pub fn rows(&self) -> &[[f32; FLOATS]] {
        &self.data.as_chunks().0[..self.count]
    }

    /// The rows and the free room behind them.
    pub fn buffer(&self) -> &[f32] {
        &self.data
    }

    pub(crate) fn clear(&mut self) {
        self.data.clear();
        self.count = 0;
    }

    pub(crate) fn push(&mut self, row: &[f32; FLOATS]) {
        self.data.extend_from_slice(row);
        self.count += 1;
    }

    /// Moves all rows of `other` behind the ones here.
    pub(crate) fn append(&mut self, other: &mut Batch) {
        self.data.append(&mut other.data);
        self.count += std::mem::take(&mut other.count);
    }

    /// Fills up the room. Nothing is pushed after this until `clear`.
    pub(crate) fn close(&mut self) {
        if self.count > self.room || self.count * LEAST_USE < self.room {
            self.room = (self.count + self.count / SPARE).next_multiple_of(STEP);
        }
        self.data.resize(self.room * FLOATS, 0.0);
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn fill(batch: &mut Batch, count: usize) -> usize {
        batch.clear();
        (0..count).for_each(|row| batch.push(&[row as f32; FLOATS]));
        batch.close();
        assert_eq!(batch.count(), count);
        assert_eq!(batch.rows().len(), count);
        assert!(batch.buffer()[count * FLOATS..].iter().all(|number| *number == 0.0));
        batch.buffer().len() / FLOATS
    }

    #[test]
    fn room_stays_while_the_count_goes_up_and_down() {
        let mut batch = Batch::default();
        let room = fill(&mut batch, 1000);
        assert_eq!(room, 1280);
        for count in [1100, 1280, 700, 320, 1200] {
            assert_eq!(fill(&mut batch, count), room, "{count}");
        }
    }

    #[test]
    fn room_follows_when_the_need_is_another_one() {
        let mut batch = Batch::default();
        fill(&mut batch, 5000);
        assert_eq!(fill(&mut batch, 100), 256);
        assert_eq!(fill(&mut batch, 257), 512);
        assert_eq!(fill(&mut batch, 0), 0);
    }
}
