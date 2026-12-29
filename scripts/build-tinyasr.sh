#!/bin/bash
# Build TinyASR (vendor/tinyasr, GPL v3 or later) as the library Ledgelings loads for
# dictation on this Mac: build/tinyasr/libtinyasr.dylib. scripts/make-app.sh runs it.
#
# Needs Rust 1.85 or newer: `brew install rustup && rustup toolchain install stable --profile minimal`.
# The source has no dependencies, so nothing is fetched from crates.io.
set -euo pipefail
cd "$(dirname "$0")/.."
for bin in "$HOME/.cargo/bin" /opt/homebrew/opt/rustup/bin /usr/local/opt/rustup/bin; do
    [ -d "$bin" ] && PATH="$PATH:$bin"
done
command -v cargo >/dev/null || { echo "TinyASR needs Rust: brew install rustup && /opt/homebrew/opt/rustup/bin/rustup toolchain install stable --profile minimal" >&2; exit 1; }
OUT="$PWD/build/tinyasr"
mkdir -p "$OUT"
# CARGO_TARGET_DIR keeps the build out of vendor/, which stays exactly as published.
CARGO_TARGET_DIR="$OUT/target" MACOSX_DEPLOYMENT_TARGET=26.0 cargo rustc --manifest-path vendor/tinyasr/Cargo.toml \
    --release --offline --lib --features c-api --crate-type cdylib -- -C link-arg=-Wl,-install_name,@rpath/libtinyasr.dylib
cp "$OUT/target/release/libtinyasr.dylib" "$OUT/libtinyasr.dylib"
echo "built build/tinyasr/libtinyasr.dylib"
