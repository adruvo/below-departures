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
    let airport = read(&format!("airports/{airport}.json"));
    let content =
        Content::parse(&read("parts.json"), &read("bags.json"), &read("airlines.json"), &airport);
    Arc::new(content.expect("content is valid"))
}
