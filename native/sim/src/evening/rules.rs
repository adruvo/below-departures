//! What an evening changes at its airport: the hours of flights, one day, or every day from then on.

use crate::content::{Content, FlightDef};
use crate::evening::{DayRules, Hours, Stays};

/// Seconds that the last bag has at least where a plane leaves sooner.
const WAY: u32 = 20;

impl Stays {
    /// Writes them into the airport of this day and of every one after it.
    pub fn write_into(&self, content: &mut Content) {
        let airport = &mut content.airport;
        airport.damp.extend(&self.damp);
        if self.fuse.is_some() {
            (airport.power, airport.first_power) = (self.fuse, None);
        }
    }
}

impl DayRules {
    /// Writes them into the airport of this one day.
    pub fn write_into(&self, content: &mut Content) {
        let airport = &mut content.airport;
        airport.tape.extend(&self.tape);
        airport.rests.extend(&self.rests);
        airport.spells.extend(&self.spells);
        if let Some(seconds) = self.announce {
            let late = airport.flights.iter_mut().filter_map(|flight| flight.announce.as_mut());
            late.for_each(|before| *before = seconds);
        }
        let Some(sooner) = self.sooner else { return };
        for flight in airport.flights.iter_mut().filter(|flight| flight.open > sooner.after) {
            flight.open -= sooner.seconds;
            flight.close -= sooner.seconds;
            flight.checkin.1 = flight.checkin.1.min(flight.close - WAY);
        }
    }
}

impl Hours {
    pub fn write_into(&self, flight: &mut FlightDef) {
        fn write<T: Copy>(value: &mut T, new: Option<T>) {
            *value = new.unwrap_or(*value);
        }
        write(&mut flight.checkin, self.checkin);
        write(&mut flight.open, self.open);
        write(&mut flight.close, self.close);
        write(&mut flight.bags, self.bags);
        write(&mut flight.stand, self.stand);
        write(&mut flight.source, self.hall);
        if self.alone {
            flight.transfers.clear();
        }
    }
}
