# Solana Stablecoin — Codespaces Repo Template

This repo scaffolds a **ready-to-develop** Solana Anchor workspace in **GitHub Codespaces** for building a stablecoin.

## What you get

- **Devcontainer** that auto-installs Solana CLI, Anchor (via `avm`), Rust deps, and `spl-token-cli`.
- Bootstrap script that runs `anchor init`, wires in a minimal **program** that controls minting via a **PDA**, and drops a working test.
- Clean `.gitignore` for Rust/Node/Anchor.

---

## Quick start (GitHub)

1. Create a new empty repo on GitHub (e.g., `solana-stablecoin`).
2. Download this repo template ZIP and upload/extract its contents into your new repo (or push via git).
3. In GitHub, click **Code → Codespaces → Create codespace on main**.

The devcontainer will build and run **post-create** installs automatically.

---

## Initialize the Anchor project

Open a terminal **inside Codespaces**:

```bash
# 1) (One-time) bootstrap: creates Anchor project + program code + test files
bash scripts/bootstrap.sh

# 2) Start a local validator in a split terminal
solana-test-validator --reset
```

In another terminal:

```bash
# 3) Airdrop some SOL for localnet
solana airdrop 10

# 4) Build & test
anchor build
anchor test
```

If `anchor test` prints a PDA and asks you to set mint authority, run the printed `spl-token authorize ...` command once, then re-run `anchor test`.

---

## Devnet deploy (optional)

```bash
solana config set --url https://api.devnet.solana.com
solana airdrop 2
anchor deploy
```

You will need to create a **new mint on devnet** and repeat the PDA **mint authority** step.

---

## Repo layout

```
.
├─ .devcontainer/
│  └─ devcontainer.json        # Codespaces setup
├─ scripts/
│  ├─ install.sh               # Post-create installs Solana, Anchor, SPL CLI
│  └─ bootstrap.sh             # Scaffolds Anchor project + example program
├─ scaffold/
│  └─ tests/stablecoin.ts      # Gets copied into ./stablecoin/tests/
├─ .gitignore
└─ README.md
```

---

## Notes

- The initial `declare_id!` in the program is a placeholder. After first `anchor build` / `anchor deploy`, Anchor will guide you to update IDs as needed.
- For a collateralized version (vaults + oracle), extend this program with deposit/mint/burn/redeem using `anchor_spl::token` CPIs and a Pyth price feed.

Happy building! 🚀
