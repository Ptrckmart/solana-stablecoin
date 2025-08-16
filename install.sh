#!/usr/bin/env bash
set -euo pipefail

echo ">>> Installing build essentials (if needed)"
sudo apt-get update -y && sudo apt-get install -y pkg-config libssl-dev libudev-dev

echo ">>> Ensuring Rust components"
rustup component add rustfmt clippy

echo ">>> Installing Solana CLI (stable)"
sh -c "$(curl -sSfL https://release.solana.com/stable/install)"
SOL_BIN="$HOME/.local/share/solana/install/active_release/bin"
if ! grep -q "$SOL_BIN" "$HOME/.bashrc"; then
  echo 'export PATH="$HOME/.local/share/solana/install/active_release/bin:$PATH"' >> "$HOME/.bashrc"
fi
export PATH="$SOL_BIN:$PATH"
solana --version || true

echo ">>> Installing Anchor via avm"
cargo install --git https://github.com/coral-xyz/anchor avm --locked
avm install latest
avm use latest
anchor --version || true

echo ">>> Installing SPL Token CLI"
cargo install spl-token-cli

echo ">>> Setup local Solana config"
mkdir -p "$HOME/.config/solana"
if [ ! -f "$HOME/.config/solana/id.json" ]; then
  solana-keygen new --no-bip39-passphrase -o "$HOME/.config/solana/id.json" <<< "y"
fi
solana config set --url localhost

echo ">>> Done. Open a new terminal to ensure PATH is refreshed, or run: source ~/.bashrc"
