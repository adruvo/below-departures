#!/bin/sh
# Builds the simulation (native/) and puts the library where Godot loads it, twice: with the solver bot
# for the editor, tools and tests, and without it for exports. Linux.
set -eu
cd "$(dirname "$0")/../native"
target="${CARGO_TARGET_DIR:-$PWD/target}"
home=../addons/simulation/bin/linux
mkdir -p "$home"
cargo build --release --locked --package bridge --features tools
cp "$target/release/libbelow_departures.so" "$home/libbelow_departures_tools.so"
cargo build --release --locked --package bridge
cp "$target/release/libbelow_departures.so" "$home/"
echo "Built addons/simulation/bin/linux"
