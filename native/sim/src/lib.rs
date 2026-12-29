//! The rules of Below Departures.
//!
//! A plain library: no engine, no clock, no global random. The same seed and the same commands
//! give the same airport, tick by tick. There is no float in here: what to draw is worked out by the
//! crate `picture`.
//!
//! The flow of a tick is in [`world::World::step`], the movement of bags in [`flow`].

mod animals;
pub mod arrival;
pub mod audit;
pub mod bag;
pub mod books;
pub mod cause;
pub mod command;
pub mod content;
mod day;
mod desks;
pub mod edit;
pub mod evening;
pub mod event;
pub mod farewell;
pub mod flight;
pub mod flow;
pub mod fuse;
pub mod gates;
pub mod geometry;
pub mod grid;
pub mod heat;
pub mod history;
pub mod hold;
pub mod incident;
pub mod jam;
pub mod keepsake;
pub mod layout;
pub mod line;
pub mod network;
pub mod node;
pub mod order;
pub mod outlook;
pub mod part;
pub mod planner;
pub mod preview;
pub mod rates;
mod refs;
pub mod replay;
pub mod report;
pub mod ring;
pub mod rng;
pub mod rule;
pub mod save;
pub mod scenario;
pub mod shape;
pub mod share;
pub mod tip;
pub mod trace;
pub mod units;
pub mod upstairs;
pub mod wish;
pub mod world;

pub use command::{Command, CommandError};
pub use event::Event;
pub use world::World;

/// Raised whenever the same orders give another day. A test with recorded days asks for it.
pub const RULES: u32 = 3;

/// Of this library and of the rules in it.
pub fn version() -> String {
    format!("{} / {RULES}", env!("CARGO_PKG_VERSION"))
}
