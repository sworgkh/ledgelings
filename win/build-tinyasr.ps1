# Build TinyASR (vendor/tinyasr, GPL v3 or later) as win/build-tinyasr/tinyasr.dll, which Ledgelings loads for
# dictation on this computer. publish.ps1 runs it, and goes on without it when it fails. Needs Rust 1.85 or newer with the MSVC build tools:
# https://rustup.rs. The source has no dependencies, so nothing is fetched from crates.io.
$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent
$out = Join-Path $PSScriptRoot "build-tinyasr"
if (-not (Get-Command cargo -ErrorAction SilentlyContinue)) { Write-Error "TinyASR needs Rust: https://rustup.rs" }
New-Item -ItemType Directory -Force $out | Out-Null
$env:CARGO_TARGET_DIR = Join-Path $out "target"
# The C runtime goes inside, so the DLL needs nothing installed.
$env:RUSTFLAGS = "-C target-feature=+crt-static"
& cargo rustc --manifest-path (Join-Path $root "vendor/tinyasr/Cargo.toml") --release --offline --lib --features c-api --target x86_64-pc-windows-msvc --crate-type cdylib
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
Copy-Item (Join-Path $out "target/x86_64-pc-windows-msvc/release/tinyasr.dll") (Join-Path $out "tinyasr.dll") -Force
Write-Host "built $out\tinyasr.dll"
