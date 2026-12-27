//! The people who stand in the hall by day.

use godot::prelude::*;
use sim::grid::Cell;

use crate::SimWorld;
use crate::convert::to_dictionary;

#[godot_api(secondary)]
impl SimWorld {
    /// Everybody who works here by now, in the order in which they came.
    #[func]
    fn colleagues(&self) -> PackedStringArray {
        self.world().colleagues().into_iter().map(GString::from).collect()
    }

    /// Who stands in the hall tomorrow, or today.
    #[func]
    fn on_shift(&self) -> PackedStringArray {
        self.world().on_shift().iter().map(GString::from).collect()
    }

    /// So many of them stand in the hall on one day.
    #[func]
    fn shift_seats(&self) -> i64 {
        self.world().content.airport.shift.as_ref().map_or(0, |shift| shift.seats as i64)
    }

    /// Whether somebody on shift still waits for a word today.
    #[func]
    fn is_waiting(&self, person: GString) -> bool {
        self.world().question(&person.to_string()).is_some_and(|asks| asks.all_day)
    }

    /// What would come of it if somebody on shift were sent to a field: `flight`, `hall` or `cell` as the
    /// order wants them, `helps` for the flight and `bags` for how many are carried. Empty when nothing would.
    #[func]
    fn pointed(&self, person: GString, cell: Vector2i) -> VarDictionary {
        let cell = Cell::new(cell.x as i16, cell.y as i16);
        let pointed = self.world().pointed(&person.to_string(), cell);
        pointed.map_or_else(VarDictionary::new, |pointed| to_dictionary(&pointed))
    }
}
