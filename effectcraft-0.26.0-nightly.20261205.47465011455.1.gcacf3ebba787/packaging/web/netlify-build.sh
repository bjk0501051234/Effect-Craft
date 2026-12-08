#!/usr/bin/env bash
# Netlify CI build: compile the real Rust/WebAssembly app, then publish its static files.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

export CARGO_HOME="${CARGO_HOME:-$HOME/.cargo}"
export RUSTUP_HOME="${RUSTUP_HOME:-$HOME/.rustup}"
export PATH="$CARGO_HOME/bin:$PATH"

if ! command -v rustup >/dev/null 2>&1; then
  if ! command -v curl >/dev/null 2>&1; then
    echo "error: curl is required to install the Rust toolchain" >&2
    exit 1
  fi
  echo "Installing Rust toolchain manager..."
  curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --profile minimal --default-toolchain stable
  export PATH="$CARGO_HOME/bin:$PATH"
fi

# The workspace requires Rust 1.95 or newer and builds for wasm32-unknown-unknown.
rustup toolchain install stable --profile minimal
rustup default stable
rustup target add wasm32-unknown-unknown --toolchain stable

# Keep wasm-bindgen CLI exactly aligned with the wasm-bindgen crate pinned by this source.
WASM_BINDGEN_VERSION="$(sed -n 's/^const WASM_BINDGEN: &str = "\(.*\)";$/\1/p' xtask/src/main.rs)"
if [[ -z "$WASM_BINDGEN_VERSION" ]]; then
  echo "error: could not determine the pinned wasm-bindgen version" >&2
  exit 1
fi
if ! command -v wasm-bindgen >/dev/null 2>&1 || ! wasm-bindgen --version | grep -qF "$WASM_BINDGEN_VERSION"; then
  cargo install wasm-bindgen-cli --version "$WASM_BINDGEN_VERSION" --locked
fi

export CARGO_BUILD_JOBS="${CARGO_BUILD_JOBS:-2}"
export CARGO_TARGET_DIR="${CARGO_TARGET_DIR:-$ROOT/target}"

# This is the project's own release build path; it creates the actual .wasm + JS app.
cargo xtask web

DIST_DIR="$CARGO_TARGET_DIR/web/dist"
for required in index.html effectcraft_web.js effectcraft_web_bg.wasm worker.js audio-worklet.js sw.js manifest.webmanifest; do
  if [[ ! -s "$DIST_DIR/$required" ]]; then
    echo "error: WebAssembly build did not produce $DIST_DIR/$required" >&2
    exit 1
  fi
done

# Netlify reads _headers from the published directory.
cp packaging/web/_headers "$DIST_DIR/_headers"
echo "Netlify publish directory ready: $DIST_DIR"
ls -lh "$DIST_DIR/index.html" "$DIST_DIR/effectcraft_web.js" "$DIST_DIR/effectcraft_web_bg.wasm"
