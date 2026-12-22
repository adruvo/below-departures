#!/bin/sh
# Builds the simulation (native/) and puts the library where Godot loads it. Linux.
set -eu
cd "$(dirname "$0")/../native"
target="${CARGO_TARGET_DIR:-$PWD/target}"
cargo build --release --package bridge
mkdir -p ../addons/simulation/bin/linux
cp "$target/release/libbelow_departures.so" ../addons/simulation/bin/linux/
echo "Built addons/simulation/bin/linux/libbelow_departures.so"
