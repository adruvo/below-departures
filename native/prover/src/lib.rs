//! Airports built without a player.
//!
//! - [`bot`] plays whole airports. The tests use it to prove that every contract can be won,
//!   the game uses it for the airport behind the main menu.
//! - [`drafts`] has its floor plans, drawn by [`comb`], [`screened`] and [`grand`].
//! - [`machine`] puts whole machines together from one idea each, out of a [`yard`] behind every
//!   check-in hall and a way to the gates.
//! - [`boards`] solves the boards of the Model Room.
//! - [`wished`] learns machines for what airlines wish beyond their percent.
//! - [`copy`] carries the machine of one airport to the next.
//! - [`calendar`] plays the evenings of `content/evenings`.
//! - [`orders`] reads what a player does out of a text.
//! - [`picture`] writes a floor plan as text.
//! - [`stress`] makes the big machine of the performance budget.

pub mod advised;
pub mod asked;
pub mod boards;
pub mod bot;
pub mod calendar;
pub mod canvas;
pub mod clumsy;
pub mod comb;
pub mod copy;
pub mod drafts;
pub mod evening;
pub mod grand;
pub mod hall;
pub mod machine;
pub mod orders;
pub mod picture;
pub mod screened;
pub mod stress;
pub mod wished;
pub mod yard;

#[cfg(test)]
mod tests {
    use std::path::Path;

    use sim::content::Content;

    pub fn content(airport: &str) -> Content {
        let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../content");
        let read = |path: &str| std::fs::read_to_string(root.join(path)).expect("files exist");
        Content::read(airport, read).expect("content is valid")
    }
}
