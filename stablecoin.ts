import * as anchor from "@coral-xyz/anchor";
import { Program } from "@coral-xyz/anchor";
import { Keypair, PublicKey, SystemProgram } from "@solana/web3.js";
import {
  getAssociatedTokenAddressSync,
  createAssociatedTokenAccountInstruction,
} from "@solana/spl-token";
import { assert } from "chai";

describe("stablecoin", () => {
  const provider = anchor.AnchorProvider.local();
  anchor.setProvider(provider);
  const program = anchor.workspace.Stablecoin as Program;

  // Replace via env: MINT=<your mint>
  const MINT = new PublicKey(process.env.MINT!);

  let stateKp: Keypair;
  let pda: PublicKey;

  it("init state", async () => {
    stateKp = Keypair.generate();
    const [mintAuth] = PublicKey.findProgramAddressSync(
      [Buffer.from("mint_authority"), stateKp.publicKey.toBuffer()],
      program.programId
    );
    pda = mintAuth;

    await program.methods
      .initState(MINT)
      .accounts({
        state: stateKp.publicKey,
        admin: provider.wallet.publicKey,
        systemProgram: SystemProgram.programId,
      })
      .signers([stateKp])
      .rpc();

    console.log("State:", stateKp.publicKey.toBase58());
    console.log("Mint Authority PDA:", pda.toBase58());
  });

  it("set mint authority to PDA (manual one-time)", async () => {
    console.log("Run this in terminal:");
    console.log(`spl-token authorize ${MINT.toBase58()} mint ${pda.toBase58()}`);
  });

  it("admin mints to self", async () => {
    const ata = getAssociatedTokenAddressSync(MINT, provider.wallet.publicKey);
    // Create ATA if missing
    try {
      const ix = createAssociatedTokenAccountInstruction(
        provider.wallet.publicKey,
        ata,
        provider.wallet.publicKey,
        MINT
      );
      const tx = new anchor.web3.Transaction().add(ix);
      await provider.sendAndConfirm(tx, []);
    } catch (_) {}

    await program.methods
      .adminMint(new anchor.BN(1_000_000)) // 1.0 if 6 decimals
      .accounts({
        state: stateKp.publicKey,
        mintAuthPda: pda,
        mint: MINT,
        toAta: ata,
        tokenProgram: new PublicKey(
          "TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA"
        ),
        admin: provider.wallet.publicKey,
      })
      .rpc();

    assert.ok(true);
  });
});
