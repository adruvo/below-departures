//! The rules of Below Departures.
//!
//! A plain library: no engine, no clock, no global random. The same seed and the same commands
//! give the same airport, tick by tick. Everything that decides an outcome uses integers; floats
//! appear only in [`geometry`] and [`snapshot`], which describe where to draw.
//!
//! The flow of a tick is in [`world::World::step`], the movement of bags in [`flow`].

mod animals;
pub mod audit;
pub mod bag;
pub mod batch;
pub mod campaign;
pub mod cause;
pub mod command;
pub mod content;
mod day;
mod desks;
pub mod edit;
pub mod endless;
pub mod evening;
pub mod event;
pub mod flight;
pub mod flow;
pub mod fuse;
pub mod gates;
pub mod geometry;
pub mod grid;
pub mod heat;
pub mod history;
pub mod jam;
pub mod layout;
pub mod line;
pub mod models;
pub mod network;
pub mod node;
pub mod part;
pub mod planner;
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
pub mod snapshot;
pub mod tip;
pub mod trace;
pub mod trouble;
pub mod units;
pub mod wish;
pub mod works;
pub mod world;

pub use command::{Command, CommandError};
pub use event::Event;
pub use world::World;

/// Raised whenever the same orders give another day. A test with recorded days asks for it.
pub const RULES: u32 = 1;

pub fn version() -> &'static str {
    env!("CARGO_PKG_VERSION")
}
