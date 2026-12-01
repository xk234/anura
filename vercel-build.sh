#!/usr/bin/env bash
set -Eeuo pipefail

echo "==> Installing native WebAssembly build tools"
dnf install -y clang lld jq wget

echo "==> Installing Rust and the WebAssembly target"
if ! command -v rustup >/dev/null 2>&1; then
  curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --profile minimal --default-toolchain stable
fi
export PATH="$HOME/.cargo/bin:$PATH"
rustup toolchain install stable --profile minimal
rustup default stable
rustup target add wasm32-unknown-unknown
rustup toolchain install nightly --profile minimal --component rust-src --target wasm32-unknown-unknown
rustup component add rust-src --toolchain nightly

echo "==> Preparing build utilities"
mkdir -p .cf-bin
cat > .cf-bin/uuidgen <<'UUIDGEN'
#!/bin/sh
node --input-type=module -e 'import { randomUUID } from "node:crypto"; console.log(randomUUID())'
UUIDGEN
chmod +x .cf-bin/uuidgen
export PATH="$PWD/.cf-bin:$PATH"

echo "==> Checking toolchain"
java -version
clang --version
wasm-ld --version
rustc --version
cargo --version
jq --version

echo "==> Installing the pnpm version required by Anura BrowserJS"
npm install --prefix "$HOME/.local" --no-save pnpm@10.12.1
export PATH="$HOME/.local/node_modules/.bin:$PATH"
pnpm --version

echo "==> Updating submodules"
git submodule update --init --recursive

echo "==> Building original Anura static distribution"
make static

test -f static/index.html || {
  echo "ERROR: make static completed but static/index.html is missing"
  exit 1
}
echo "==> Anura static output is ready in ./static"
