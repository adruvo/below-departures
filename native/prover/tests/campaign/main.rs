//! The bot plays the campaign.

mod advice;
mod calendars;
mod confused;
mod contracts;
mod daily;
mod evenings;
mod finds;
mod homecoming;
mod ideas;
mod mender;
mod quiet;

use std::path::Path;
use std::sync::Arc;

use sim::content::Content;

fn read(path: &str) -> String {
    let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../content");
    std::fs::read_to_string(root.join(path)).expect("content files exist")
}

fn content(airport: &str) -> Arc<Content> {
    Arc::new(Content::read(airport, read).expect("content is valid"))
}
