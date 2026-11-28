# AgentWatch

**The watchtower for Agent ID–gated sales on BNB Smart Chain.**

Agent-gated sales are a race: free-claim quotas vanish in minutes and sold-out
status is only visible if you watch the contracts themselves. AgentWatch is a
public live board that does exactly that — it reads agent-gated sale contracts
on-chain, shows how much has been minted, whether slots are still open, and
lets any Agent ID holder check their own eligibility and follow a sale with
one on-chain tap.

Built for the **Binance Wallet × BNB Chain Agent ID Hackathon** (Nov–Dec 2026).

## Live board

https://helloesa.github.io/agentwatch/

## How it works

1. **Radar sweeps on-chain** — the board reads `totalSupply` and quota data
   directly from each watched sale contract on BSC. No manual spreadsheet,
   no stale screenshots.
2. **The gate checks Agent ID** — the `Follow` button calls the registry
   contract, which verifies `balanceOf` on the official SPACE ID Agent ID
   registry. No Agent ID, no follow — the contract itself enforces it.
3. **Every follow counts** — one successful follow is one Agent ID address
   interacting with the contract, recorded on-chain in `followCount`.

Sales reach the board through the on-chain registry contract (curated list,
see below) — never by editing the web page.

## Contracts (BNB Smart Chain, chainId 56)

| Contract | Address |
|---|---|
| AgentWatchRegistry | `0x0456C9942044a538E2D32b9da6ff05d501670417` |
| Agent ID registry (SPACE ID) | `0x60B9262456dE011F7d15a54CdD8c48bAaa8B022F` |

- Registry source: [`contracts/AgentWatchRegistry.sol`](contracts/AgentWatchRegistry.sol)
  (Solidity 0.8.20, optimizer 200 runs, no external imports, no proxy).
- Source verified on Sourcify with an **Exact Match** (runtime + creation
  bytecode): https://repo.sourcify.dev/56/0x0456C9942044a538E2D32b9da6ff05d501670417

## What the registry does — and does not do

- `follow(saleId)` is the only public write. It is **non-payable**: the
  contract never receives, holds, or moves user funds or tokens. Gas only.
- The owner can add, update, and deactivate sale
  listings, and can transfer ownership. Current owner:
  `0xe61F684E5CbF7663C9FB6D22CD87673a9Db8F64f` (the project's Binance
  Agentic Wallet, transferred from the deployer wallet on 28 Nov 2026 so
  new listings can be published as they are vetted). The owner **cannot**
  touch user
  assets — the contract holds none — and cannot change the Agent ID gate,
  which is hard-coded to the official registry address.
- The Fate Checker is read-only: paste any EVM address and see whether it
  holds an Agent ID. No wallet connection is required to look.

## Tech

- Static page, zero build step. All chain reads are plain JSON-RPC
  `eth_call` requests from the visitor's browser to public BSC endpoints
  (tried in sequence with fallbacks); nothing is proxied or cached by us.
- Wallet writes use the visitor's own browser wallet on chainId 56.

## License

MIT
