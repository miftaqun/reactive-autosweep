# Rules & documentation notes (researched 2026-12-03)

## Buildathon rules — sources

- Official announcement: "Reactive Omni Buildathon: Thirty Days to Find Out
  What One Second Buys" — https://blog.reactive.network/reactive-omni-buildathon-thirty-days-to-find-out-what-one-second-buys/
  - $5,500 in REACT across three tracks: **Every Second Counts**,
    **Set It and Forget It**, **Beyond the Feed**.
  - "Set It and Forget It" = personal automations, recurring workflows,
    set-and-forget systems where speed matters less than usefulness.
    This project (a savings sweep automation) is a direct fit.
  - Timeline: hackathon begins Nov 7; **submissions close Dec 5**;
    judging Dec 6–12; winners announced Dec 14. (Deadline taken as
    Fri 5 Dec 2026 20:00 UTC per the DoraHacks listing.)
  - Submission requires: a working demo on Reactive testnet (Lasna) or
    mainnet (the announcement's own testnet-faucet links and the Omni model
    make Lasna the intended build target — Lasna builds are the norm for
    this track), a public GitHub repo, contract addresses, transaction
    hashes showing the full event → reaction → callback loop, and a demo
    video under 3 minutes.
  - Judging criteria (1–5 each): **Execution** (does it work end-to-end,
    are the transactions verifiable), **Integration** (how deeply it uses
    Reactive primitives), **Usefulness**, **Craft**.
  - Nothing in the announcement restricts "Set It and Forget It" to
    mainnet; testnet (Lasna) deployment is accepted, so no fallback to
    "Every Second Counts" was needed.
- Hackathon page: https://dorahacks.io/hackathon/reactive-omni-buildathon
  (linked from the announcement; BUIDL form fields to be confirmed at
  submission time — see BUILD-REPORT.md).

## Reactive documentation — sources for every address/pattern used

All from https://dev.reactive.network (fetched 2026-12-03):

- System contract (same on mainnet & Lasna): `0x8888888888888888888888888888888888888888`
  — "Reactive System Contract Addresses" / ReactVM pages.
- Lasna testnet: chainId **5318007**, RPC `https://lasna-rpc.rnk.dev/`,
  explorer https://lasna.reactscan.net — "Reactive Testnet" page.
- Callback proxy, Base Sepolia: `0x476F44b11F5C942c58f4c8E3d0300E5710743585`
  — "Reactive Testnet" page (callback proxy table).
- Testnet REACT faucet: send ETH on Base Sepolia to
  `0x2afaFD298b23b62760711756088F75B7409f5967`, receive REACT on Lasna at
  **100 REACT per 1 ETH** — "Get Testnet REACT Tokens" page.
  Verified live: 0.008 ETH sent → exactly 0.8 REACT received.
- Omni patterns used: `subscribe()` in the RSC constructor,
  `requestCallbackV_1_0` with `CallbackConfiguration_V_1_0`, callback
  authentication via the network-injected first payload argument
  (placeholder `address(0)`), `depositTo` reserves + `pay(uint256)`
  collection by the service provider, `REACTIVE_IGNORE` topic wildcard —
  "Reactive Smart Contracts", "Callbacks", "Payments" and "Origins &
  Destinations" pages.
