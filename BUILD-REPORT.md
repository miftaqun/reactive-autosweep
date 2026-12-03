# BUILD REPORT — Reactive Auto-Sweep

Built 2026-12-03 (WIB), ahead of the submission deadline
**Fri 5 Dec 2026 20:00 UTC (Sat 6 Dec 03:00 WIB)**.

## Track

**Set It and Forget It** — a personal, set-and-forget savings automation.
Rule source: official announcement,
https://blog.reactive.network/reactive-omni-buildathon-thirty-days-to-find-out-what-one-second-buys/
The announcement defines this track as personal automations / recurring
workflows where usefulness beats speed, and its submission section asks for
a working demo (testnet Lasna is the build target it links the faucet for),
a public repo, contract addresses, tx hashes of the full loop, and a demo
video under 3 minutes. Nothing restricts this track to mainnet, so the
"Every Second Counts" fallback was not needed. Judging: Execution,
Integration, Usefulness, Craft (1–5 each). Full notes: `NOTES-RULES.md`.

## What was built and verified on-chain

Three contracts, compiled with solc 0.8.29, deployed from the burner EVM
wallet `0xC4905aDB36c2EcBa11b589ff8Ce178D75D595A6b`:

| Contract | Chain | Address | Deploy tx |
|---|---|---|---|
| IncomeVault | Base Sepolia 84532 | `0xb7e5fe04e6e912f247a90393b6e7ad5104ab5c33` | `0x52b20225f3f0dc7cadf40e2c4451c3db813ad7bd38b067fd8462b8df19f0592b` |
| AutoSweepReactive | Lasna 5318007 | `0x569640a9c3ea26f56db0feb67f4648af381e7ecd` | `0xdb94ed62190cdad382a2b1859173373abb463a3e48b56d9517621d5d2b7220d6` |
| SavingsVault | Base Sepolia 84532 | `0x95c09bb39b258587023f317bfddd31f8d2f44c63` | `0x3978e84246f263d0b3ace77205baa25f6e948a4c60297bfbf3b6c8488d2d93d7` |

Setup transactions:
- Testnet REACT faucet: sent 0.008 ETH on Base Sepolia to the official
  faucet contract `0x2afaFD298b23b62760711756088F75B7409f5967`
  (tx `0x80e9c546a5d3c085ded16d4212248bb702fdb0526594225cd978f5262ee69bb9`),
  received exactly **0.8 REACT** on Lasna (100:1, as documented).
- RSC funded with 0.25 REACT at deployment + 0.2 REACT reserves via
  `depositTo` (tx `0x082f7eb5504668d0618a0aefa1a7d2c7e3e5d7c4110f45896483253b934dac11`).
- SavingsVault funded with 0.002 ETH at deployment + 0.0005 ETH callback
  reserves via the Base Sepolia callback proxy `depositTo`
  (tx `0xa93ddcfd046ed1aaed6d3bfb5ca28687cb7c2756df37d3a71aa392589dad5be5`).
- `setSavingsVault` wiring tx on Lasna:
  `0x4a60cabbcd807d2e69f1d739448e35adae6b3fd61c7f5e75733908cfe6d5eac1`.

### Full loop — verified TWICE (deposit → reaction → callback → sweep)

Run 1: deposit `0xed663e87…9704584` → Lasna reactive tx
`0x9bf16d03…73dab94` → callback `0x8e125511…90a5f0c` →
**Swept 0.0002 ETH** (10% of 0.0020), vault 0.0020 → 0.0018 ETH,
callback landed 7 blocks after the deposit.

Run 2: deposit `0xe227e88f…1854728a` → Lasna reactive tx
`0x93cc06e3…5a5158d` → callback `0xd81f1197…81cb211c` →
**Swept 0.00018 ETH** (10% of 0.0018), vault 0.0018 → 0.00162 ETH.

After both runs: RSC `reactions = 2`, debt = 0 on both chains, reserves
remaining 0.172 REACT (Lasna) / 0.000499 ETH (Base Sepolia) — the automation
is still armed for future deposits. Raw watcher output: `evidence/loop1.jsonl`,
`evidence/loop2.jsonl`; full record: `deployments.json`.

## Demo video

`demo.mp4` in this repo — **88.5 seconds** (limit 180s), 1280×720, English
TTS narration, frames built only from the real run data above (hashes and
amounts are the actual on-chain values). Verified with ffprobe.

## Gaps / blockers

1. **Sourcify verification failed on Sourcify's side.** Three verification
   jobs were submitted (Base Sepolia ×2, Lasna ×1); all completed with
   `compiler_error: Failed fetching solc v0.8.29 for platform bin` — the
   Sourcify server could not fetch that compiler version. One retry
   reproduced the same error. The full sources + exact compiler settings
   (solc 0.8.29, optimizer 200 runs) are in this repo, so anyone can verify
   manually, and verification can be re-run once Sourcify serves 0.8.29.
   Explorers therefore show the contracts as unverified for now; all
   behaviour above is proven by the transaction/event record instead.
2. **Amounts are small by necessity.** The burner wallet's actual Base
   Sepolia balance was 0.0144 ETH (the brief estimated ~0.235 ETH), so the
   faucet purchase (0.008 ETH) and vault funding (0.002 ETH) were scaled
   down. The sweep percentages and the full event→callback loop are
   unaffected; every figure in the README/report is the real one.
3. **DoraHacks BUIDL form fields** were not enumerated field-by-field (the
   form requires a logged-in session). The values below are ready to paste
   into the standard DoraHacks submission form.

## Exact DoraHacks submission fields (ready to paste)

- **Project name:** Reactive Auto-Sweep
- **Track:** Set It and Forget It
- **Tagline:** Set-and-forget savings: every deposit into your vault
  automatically sweeps 10% of your savings balance aside — no keeper, no
  bot, no cron job. Powered by Reactive Smart Contracts.
- **Description:** (use README.md, first sections)
  Reactive Auto-Sweep is a personal savings automation built on Reactive
  Network. An IncomeVault on Base Sepolia emits an event on every ETH
  deposit. A Reactive Smart Contract on Lasna subscribes to that event and,
  within seconds, delivers a callback to a SavingsVault on Base Sepolia,
  which moves 10% of its balance to the owner's savings address and emits a
  Swept event. The callback is authenticated by the callback proxy and the
  network-injected reactive-contract address; both contracts run on
  pre-funded reserves, so the automation keeps working unattended. The full
  deposit → reaction → callback loop was executed twice on testnet and is
  verifiable on Basescan and Reactscan (hashes in the repo README).
- **Public GitHub repo:** TO BE CREATED BY PARENT AGENT (this local repo),
  then paste its URL.
- **Demo video:** `demo.mp4` (88s) — upload to YouTube/DoraHacks as the
  form requires.
- **Contract addresses:**
  - IncomeVault (Base Sepolia): 0xb7e5fe04e6e912f247a90393b6e7ad5104ab5c33
  - SavingsVault (Base Sepolia): 0x95c09bb39b258587023f317bfddd31f8d2f44c63
  - AutoSweepReactive (Reactive Lasna): 0x569640a9c3ea26f56db0feb67f4648af381e7ecd
- **Full-loop transaction hashes:**
  - Run 1 deposit: 0xed663e87336d933cce17f94ece7d412189533b71d30db3c36a475d5bc9704584
  - Run 1 reactive tx (Lasna): 0x9bf16d03baba209fe9981941bdb335e47e47a35811d50497d8c54129973dab94
  - Run 1 callback: 0x8e125511151e0b7ce56a1663a8d35f295c4e9cf5a382abe05ea7b0b3390a5f0c
  - Run 2 deposit: 0xe227e88f784c97d1fcc61a96854abd67084c2ed5bf3de5b92be21ee51854728a
  - Run 2 reactive tx (Lasna): 0x93cc06e3cf779eb11aa13ad675ba84d3d2165d81ed88721340bdb60bd5a5158d
  - Run 2 callback: 0xd81f119741009cf20bc04d50a43a2e0b7fb984af54a5c7e356645c7381cb211c
- **Chains:** Base Sepolia (84532) + Reactive Lasna testnet (5318007)
