#!/usr/bin/env bash
set -euo pipefail

# Run from repo root inside Codespaces
PROJECT="stablecoin"

echo ">>> Creating Anchor workspace: $PROJECT"
if [ -d "$PROJECT" ]; then
  echo "Directory '$PROJECT' already exists. Skipping anchor init."
else
  anchor init "$PROJECT"
fi

# Update dependencies in Cargo.toml
CARGO_TOML="$PROJECT/programs/$PROJECT/Cargo.toml"
if [ -f "$CARGO_TOML" ]; then
  echo ">>> Updating $CARGO_TOML deps"
  # Replace [dependencies] block or append
  if grep -q "anchor-lang" "$CARGO_TOML"; then
    sed -i.bak 's/^anchor-lang = .*/anchor-lang = "0.30.0"/' "$CARGO_TOML"
    if grep -q "anchor-spl" "$CARGO_TOML"; then
      sed -i.bak 's/^anchor-spl = .*/anchor-spl = { version = "0.30.0", features = ["token","associated-token"] }/' "$CARGO_TOML"
    else
      printf '\nanchor-spl = { version = "0.30.0", features = ["token","associated-token"] }\n' >> "$CARGO_TOML"
    fi
  else
    printf '\n[dependencies]\nanchor-lang = "0.30.0"\nanchor-spl = { version = "0.30.0", features = ["token","associated-token"] }\n' >> "$CARGO_TOML"
  fi
fi

# Write program code
LIB_RS="$PROJECT/programs/$PROJECT/src/lib.rs"
mkdir -p "$(dirname "$LIB_RS")"
cat > "$LIB_RS" << 'RS'
// Minimal "Track A" stablecoin: program-controlled mint authority via PDA
use anchor_lang::prelude::*;
use anchor_spl::token::{self, Burn, Mint, MintTo, Token, TokenAccount};

declare_id!("stablecoin1111111111111111111111111111111111");

#[program]
pub mod stablecoin {
    use super::*;

    pub fn init_state(ctx: Context<InitState>, mint: Pubkey) -> Result<()> {
        let state = &mut ctx.accounts.state;
        state.admin = ctx.accounts.admin.key();
        state.mint = mint;
        let (_pda, bump) = Pubkey::find_program_address(
            &[b"mint_authority", ctx.accounts.state.key().as_ref()],
            ctx.program_id,
        );
        state.mint_auth_bump = bump;
        Ok(())
    }

    pub fn admin_mint(ctx: Context<AdminMint>, amount: u64) -> Result<()> {
        require_keys_eq!(ctx.accounts.state.admin, ctx.accounts.admin.key(), StableError::Unauthorized);
        let seeds: &[&[u8]] = &[
            b"mint_authority",
            ctx.accounts.state.key().as_ref(),
            &[ctx.accounts.state.mint_auth_bump],
        ];
        let cpi = CpiContext::new_with_signer(
            ctx.accounts.token_program.to_account_info(),
            MintTo {
                mint: ctx.accounts.mint.to_account_info(),
                to: ctx.accounts.to_ata.to_account_info(),
                authority: ctx.accounts.mint_auth_pda.to_account_info(),
            },
            &[seeds],
        );
        token::mint_to(cpi, amount)?;
        Ok(())
    }

    pub fn burn_self(ctx: Context<BurnSelf>, amount: u64) -> Result<()> {
        let cpi = CpiContext::new(
            ctx.accounts.token_program.to_account_info(),
            Burn {
                mint: ctx.accounts.mint.to_account_info(),
                from: ctx.accounts.from_ata.to_account_info(),
                authority: ctx.accounts.owner.to_account_info(),
            },
        );
        token::burn(cpi, amount)?;
        Ok(())
    }
}

#[derive(Accounts)]
pub struct InitState<'info> {
    #[account(init, payer = admin, space = 8 + State::LEN)]
    pub state: Account<'info, State>,
    #[account(mut)]
    pub admin: Signer<'info>,
    pub system_program: Program<'info, System>,
}

#[derive(Accounts)]
pub struct AdminMint<'info> {
    #[account(mut, has_one = mint)]
    pub state: Account<'info, State>,
    /// CHECK: PDA signer (mint authority)
    #[account(
        seeds = [b"mint_authority", state.key().as_ref()],
        bump = state.mint_auth_bump
    )]
    pub mint_auth_pda: UncheckedAccount<'info>,
    #[account(mut, address = state.mint)]
    pub mint: Account<'info, Mint>,
    #[account(mut)]
    pub to_ata: Account<'info, TokenAccount>,
    pub token_program: Program<'info, Token>,
    pub admin: Signer<'info>,
}

#[derive(Accounts)]
pub struct BurnSelf<'info> {
    pub mint: Account<'info, Mint>,
    #[account(mut, has_one = owner)]
    pub from_ata: Account<'info, TokenAccount>,
    pub owner: Signer<'info>,
    pub token_program: Program<'info, Token>,
}

#[account]
pub struct State {
    pub admin: Pubkey,
    pub mint: Pubkey,
    pub mint_auth_bump: u8,
}
impl State {
    pub const LEN: usize = 32 + 32 + 1;
}

#[error_code]
pub enum StableError {
    #[msg("Unauthorized")]
    Unauthorized,
}
RS

# Drop a sample test file into the project
SRC_TEST="scaffold/tests/stablecoin.ts"
DST_TEST="$PROJECT/tests/stablecoin.ts"
mkdir -p "$(dirname "$DST_TEST")"
cp "$SRC_TEST" "$DST_TEST"

echo ">>> Bootstrap complete."
echo "Next steps:"
echo "  1) Open a new terminal: run 'solana-test-validator --reset'"
echo "  2) In this terminal:     'solana airdrop 10' then 'anchor build && MINT=<YOUR_MINT> anchor test'"
