# Reactive Auto-Sweep

**Set-and-forget savings automation on Reactive Network.**
Track: **Set It and Forget It** — Reactive Omni Buildathon.

Every time income lands in your vault, 10% of your savings balance is swept
into your savings address — automatically. No keeper, no bot, no cron job,
no clicking. You set it once, and the Reactive Network runs it forever.

## How it works

```
        deposit ETH                    IncomeReceived event
  user ───────────►  IncomeVault  ─────────────────────────────┐
                     (Base Sepolia)                            │
                                                               ▼
                                          AutoSweepReactive (Reactive Lasna)
                                          subscribes to the event and
                                          requests a callback
                                                               │
                                                               ▼ callback
  savings address  ◄─── 10% of balance ───  SavingsVault (Base Sepolia)
                                            sweep() runs, emits Swept
```

1. **IncomeVault** (Base Sepolia, chainId 84532) — accepts ETH via
   `receive()`/`deposit()` and emits `IncomeReceived(address from, uint256 amount)`
   on every deposit.
2. **AutoSweepReactive** (Reactive Lasna testnet, chainId 5318007) — a Reactive
   Smart Contract subscribed to `IncomeReceived`. On each event it requests a
   callback to the SavingsVault via the Reactive system contract
   (`requestCallbackV_1_0`).
3. **SavingsVault** (Base Sepolia) — holds ETH. Its `sweep(address)` callback
   can only be executed by the Base Sepolia callback proxy, and only when the
   network injects the authorized reactive contract as the sender. Each sweep
   moves 10% of the vault balance to the savings address and emits
   `Swept(uint256 amount, uint256 atBlock)`.

Fees follow the documented Reactive model: the reactive contract and the
callback contract each hold reserves (`depositTo`) with their service
provider, and providers collect via `pay(uint256)` — see
`contracts/ReactiveBase.sol`.

## Live deployment (testnets)

| Contract | Chain | Address |
|---|---|---|
| IncomeVault | Base Sepolia (84532) | `0xb7e5fe04e6e912f247a90393b6e7ad5104ab5c33` |
| SavingsVault | Base Sepolia (84532) | `0x95c09bb39b258587023f317bfddd31f8d2f44c63` |
| AutoSweepReactive | Reactive Lasna (5318007) | `0x569640a9c3ea26f56db0feb67f4648af381e7ecd` |

Explorers:
[IncomeVault](https://sepolia.basescan.org/address/0xb7e5fe04e6e912f247a90393b6e7ad5104ab5c33) ·
[SavingsVault](https://sepolia.basescan.org/address/0x95c09bb39b258587023f317bfddd31f8d2f44c63) ·
[AutoSweepReactive](https://lasna.reactscan.net/address/0x569640a9c3ea26f56db0feb67f4648af381e7ecd)

### The full loop, run twice (all hashes real and verified on-chain)

**Run 1**
- Deposit 0.0005 ETH → IncomeVault:
  [`0xed663e87…9704584`](https://sepolia.basescan.org/tx/0xed663e87336d933cce17f94ece7d412189533b71d30db3c36a475d5bc9704584)
- Reactive transaction on Lasna:
  [`0x9bf16d03…73dab94`](https://lasna.reactscan.net/tx/0x9bf16d03baba209fe9981941bdb335e47e47a35811d50497d8c54129973dab94)
- Callback → `Swept(0.0002 ETH)`:
  [`0x8e125511…90a5f0c`](https://sepolia.basescan.org/tx/0x8e125511151e0b7ce56a1663a8d35f295c4e9cf5a382abe05ea7b0b3390a5f0c)
- SavingsVault balance: 0.0020 → 0.0018 ETH (exactly 10% swept)

**Run 2**
- Deposit 0.0005 ETH → IncomeVault:
  [`0xe227e88f…1854728a`](https://sepolia.basescan.org/tx/0xe227e88f784c97d1fcc61a96854abd67084c2ed5bf3de5b92be21ee51854728a)
- Reactive transaction on Lasna:
  [`0x93cc06e3…5a5158d`](https://lasna.reactscan.net/tx/0x93cc06e3cf779eb11aa13ad675ba84d3d2165d81ed88721340bdb60bd5a5158d)
- Callback → `Swept(0.00018 ETH)`:
  [`0xd81f1197…81cb211c`](https://sepolia.basescan.org/tx/0xd81f119741009cf20bc04d50a43a2e0b7fb984af54a5c7e356645c7381cb211c)
- SavingsVault balance: 0.0018 → 0.00162 ETH (exactly 10% swept), debt 0 on both chains

Full machine-readable record: [`deployments.json`](deployments.json) and
[`evidence/`](evidence/).

## Demo

[`demo.mp4`](demo.mp4) — 88 seconds, narrated walkthrough of the two live runs
above. Every hash and amount shown is from the actual on-chain runs.

## Reproduce

```bash
# 1. Compile (solc 0.8.29)
solc --bin --abi --optimize -o build contracts/*.sol

# 2. Get testnet REACT: send a little ETH on Base Sepolia to the faucet
#    contract 0x2afaFD298b23b62760711756088F75B7409f5967 and receive REACT
#    on Lasna at 100:1 (official testnet faucet, docs.reactive.network).

# 3. Deploy IncomeVault (Base Sepolia), then AutoSweepReactive (Lasna,
#    constructor takes the IncomeVault address; fund it + depositTo reserves),
#    then SavingsVault (Base Sepolia; constructor takes the callback proxy
#    0x476F44b11F5C942c58f4c8E3d0300E5710743585, the reactive contract address,
#    and the savings address; fund it + depositTo reserves on the proxy),
#    then call setSavingsVault() on the reactive contract.

# 4. Deposit any amount into IncomeVault and watch a Swept event land on
#    SavingsVault within seconds. scripts/loop.py automates exactly this.
```

Helper scripts live in [`scripts/`](scripts/) (`evm.py` — raw JSON-RPC +
signing driver; `loop.py` — runs one deposit and verifies the whole loop).

## Design notes

- The callback is authenticated twice: the caller must be the callback proxy,
  and the first payload argument — overwritten by the network with the
  reactive contract's address — must equal the authorized reactive contract.
- `react()` never reverts on foreign logs or before wiring is complete; a
  reverted reaction would only create debt.
- Reserves, not per-call payments: both contracts were pre-funded through
  `depositTo`, so the automation keeps running unattended — that is the point
  of the track.

## License

MIT — see [`LICENSE`](LICENSE).
