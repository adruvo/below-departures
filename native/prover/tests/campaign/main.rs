//! The bot plays the campaign.

mod confused;
mod contracts;
mod daily;
mod evenings;
mod ideas;
mod mender;
mod quiet;

use std::path::Path;
use std::sync::Arc;

use sim::content::Content;

fn content(airport: &str) -> Arc<Content> {
    let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../content");
    let read = |path: &str| std::fs::read_to_string(root.join(path)).expect("content files exist");
    Arc::new(Content::read(airport, read).expect("content is valid"))
}
