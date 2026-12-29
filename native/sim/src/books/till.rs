//! Money and stamps: what a bag brings, what a lost one costs, and who helps when nothing is left.

use crate::books::Books;
use crate::cause::Damage;
use crate::command::CommandError;
use crate::content::Content;
use crate::event::Event;

/// The least the town pays when an airport is broke.
const LEAST_HELP: u32 = 600;

impl Books {
    /// Whoever has less than this in the till may ask the town for help.
    pub fn poverty_line(content: &Content) -> u32 {
        (content.airport.money / 6).max(LEAST_HELP / 4)
    }

    /// What the town pays: enough for a plain machine.
    pub fn help(content: &Content) -> u32 {
        (content.airport.money / 2).max(LEAST_HELP)
    }

    pub(crate) fn check_help(&self, content: &Content) -> Result<(), CommandError> {
        let is_poor = self.money < Self::poverty_line(content);
        if is_poor { Ok(()) } else { Err(CommandError::NotOffered) }
    }

    pub(crate) fn take_help(&mut self, content: &Content) {
        self.money += Self::help(content);
        if self.stamps > 0 {
            self.stamps -= 1;
        } else {
            self.owed += 1;
        }
    }

    /// What the town gives for a stamp.
    pub fn stamp_price(content: &Content) -> u32 {
        (content.airport.money / 12).next_multiple_of(50)
    }

    /// While a stamp still buys parts it is worth more than money.
    pub(crate) fn check_trade(&self, content: &Content, seed: u64) -> Result<(), CommandError> {
        let is_spare = self.stamps > 0 && self.choices(content, seed).is_empty();
        if is_spare { Ok(()) } else { Err(CommandError::NotOffered) }
    }

    pub(crate) fn trade_stamp(&mut self, content: &Content) {
        self.stamps -= 1;
        self.money += Self::stamp_price(content);
    }

    /// Stamps go to the town first.
    pub(crate) fn earn_stamps(&mut self, count: u32) {
        let back = count.min(self.owed);
        self.owed -= back;
        self.stamps += count - back;
    }

    /// Books one bag that left.
    pub fn digest(&mut self, content: &Content, event: &Event, now: u32) {
        match event {
            Event::Delivered { .. } => {
                self.today.delivered += 1;
                self.today.last = now;
                self.today.income += content.airport.fee;
                self.money += content.airport.fee;
            }
            Event::Lost { reason, why, .. } => {
                let fine = content.airport.fee * reason.weight();
                *self.today.losses.entry(*reason).or_insert(0) += 1;
                Damage::count(&mut self.today.damages, why, *reason);
                let paid = fine.min(self.money);
                self.today.fines += paid;
                self.money -= paid;
                let share = content.airport.fee * reason.share() / 100;
                self.today.income += share;
                self.money += share;
            }
            Event::Opened { .. } => self.today.opened += 1,
            _ => {}
        }
    }
}
