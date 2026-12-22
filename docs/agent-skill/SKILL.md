---
name: florin-contracts
description: "Use when reading or interacting with Florin smart contracts on Robinhood Chain: discover deployments, inspect SPY-backed FUSD positions, prepare borrowing or repayment, manage rates, use the Stability Pool, redeem FUSD, or integrate Leverage and USDG routes. Includes ABI entry points, approval and token flows, market-pause rules, indexer queries, and transaction verification."
version: 1.0.0
---

# Florin contract interactions

## Overview

Florin is a Liquity V2-derived borrowing protocol on Robinhood Chain. Users deposit Stock Token collateral, borrow FUSD, choose interest rates, and hold positions represented by Trove NFTs. The documented deployment is **Robinhood Chain Testnet, SPY collateral**. Do not treat these addresses as mainnet addresses.

This skill is grounded in the Florin documentation and checked against the local Solidity implementation. It is not proof that the checked-out code matches a deployed address. Read [sources and discrepancies](references/sources.md) before relying on a documentation summary as an execution rule.

Local sources:
- Contracts: `/c/f/florin-contracts/contracts/src/`
- Documentation: `/c/f/florin.so/docs/`
- Public documentation: https://docs.florin.so/
- App: https://florin.so
- GraphQL: https://graph.superposition.so/robinhood-testnet/florin

The reference files and address snapshot travel with this skill; local repository paths are optional inspection aids, not required installation paths. If source or a matching ABI is unavailable, obtain a verified ABI before preparing an unsupported call. Do not fabricate selectors or tuple layouts.

## When to use

Use for read-only position inspection, integration work, transaction preparation, and explicitly authorized execution of borrowing, repayment, collateral changes, rate changes, Earn, redemption, and supported zapper flows.

Do not treat this skill as authorization to deploy, modify governance, move funds, grant allowances, sign permits, transfer NFTs, liquidate positions, or submit transactions. A request to explain or quote a transaction is not a request to execute it. Governance and protocol maintenance require a separate task and verified permissions.

## Load the relevant reference

- [Contract calls and token flows](references/contracts.md): borrowing, approvals, rate hints, repayment, SP, redemption, liquidation, zappers.
- [GraphQL and market hours](references/data-and-market-hours.md): indexed queries, freshness, schedule decoding, pause matrix.
- [Sources, caveats, and error handling](references/sources.md): provenance, conflicting summaries, missing deployment information, failure recovery.
- [Robinhood Testnet address snapshot](references/robinhood-testnet.json): shared contracts and SPY branch, copied from the docs. Refresh and verify before spending.

## Vocabulary and units

- `boldToken`, `boldAmount`, `withdrawBold`, and `repayBold` are retained Solidity names for **FUSD**, not a second token to buy.
- A Trove is a collateralized debt position. Identify it by `(chain, troveManager, troveId)`, not by ID alone. Keep IDs as strings or arbitrary-precision integers.
- SPY is ERC-20 Stock Token collateral, not native ETH. Legacy `_ETHAmount` argument names in interfaces do not change that.
- Core collateral/debt amounts and protocol ratios use 18-decimal precision in the documented deployment. Query token decimals and verify exchange scales for integrations; never assume USDG has the same scale.
- Annual interest rates are fixed-point fractions: `1e18` is 100%. Graph percentage strings are already display-ready and must not be encoded directly as contract rates.
- Use integer/fixed-point arithmetic and parse decimal strings without floating-point round trips. Reject excess precision rather than silently rounding user amounts.
- `maxUpfrontFee` is an absolute FUSD amount; redemption `maxFeePercentage`/`maxFeePct` is a fixed-point rate. Do not interchange them.

## Mandatory preflight

1. Establish the intended chain, wallet, collateral branch, operation, amount, recipients, and whether the user wants a read, unsigned transaction, simulation, or broadcast. For spending, establish fee/slippage ceilings and any delegated permissions.
2. Verify the RPC's chain ID against independently trusted network configuration and the wallet's chain. The docs address manifest does **not** contain an RPC URL or chain ID; do not infer them from the graph URL or trust an RPC's own answer as independent confirmation.
3. Load the address manifest. Check nonempty deployed code and cross-check contract relationships through `AddressesRegistry`, `CollateralRegistry`, and the target contracts. Nonempty bytecode alone is not deployment verification. Resolve matching source/ABI and, where available, deployment/build provenance. Stop on mismatches.
4. Discover the collateral index with `totalCollaterals()`, `getToken(index)`, and `getTroveManager(index)`. Do not hardcode SPY's index or assume the number of branches can never change.
5. Choose one recent block for a coherent snapshot: balances, allowances, trove ownership/status, latest debt/collateral, branch totals, thresholds, fee quote, price, market pause, and shutdown. Record its number and hash. Detect reorgs or inconsistent RPC responses; refresh before signing.
6. Read `TroveNFT.ownerOf`, BorrowerOperations managers/receiver, interest delegate, and batch membership. Zapper permissions have an additional layer. NFT ownership is not evidence that old delegations have been cleared.
7. Read `priceFeed.isStockPaused()`, simulate `fetchPrice()` using `eth_call`, and read shutdown state. Decode **all** price result fields: `(lastGoodPrice, oracleDown, stockPaused)`. Do not use the legacy Liquity two-field ABI. `fetchPrice` is non-view and can update state/shut down a branch if actually submitted; use a read simulation for inspection.
8. Compute complete resulting debt, including upfront fee, accrued interest, redistribution and batch management fees where relevant. Check both individual and branch collateral constraints. Obtain current insertion hints when needed.
9. Inspect exactly which address spends each token. Use bounded approvals only when the chosen route requires them. Never request private keys, seed phrases, browser-storage exports, or secret/signature material in chat/logs. Use an existing wallet or secure signer; do not put raw keys in commands.
10. Simulate the exact `from`, `to`, `data`, and native `value`, then estimate gas. Simulate again after prerequisites such as approvals confirm. A successful simulation is not a guarantee of inclusion-time success. A revert is not a reason to raise gas or remove protections.

If any prerequisite is unavailable, report it as unavailable, not zero or permission to continue.

## Economic and state constraints

Read current deployed values; these are the documented/source baseline for SPY:

| Item | Baseline / implication |
| --- | --- |
| Individual minimum collateral ratio (MCR) | 110%; calculated using complete debt, not just tokens received |
| Critical collateral ratio (CCR) | 130% branch-wide; individual capacity is not sufficient |
| Shutdown collateral ratio (SCR) | 110%; shutdown is different from scheduled pause |
| Batch collateral buffer (BCR) | Additional 10 percentage points for opening/joining/adjusting where enforced |
| Minimum debt | 1,000 FUSD; source checks resulting debt including fees, while app borrowing forms require at least 1,000 borrowed |
| Annual interest range | 0.5%–250% |
| Borrowing fee | Seven days of the branch's average interest, added to debt; use HintHelpers rather than a guessed formula |
| Premature rate-change period | Seven days; get a fresh quote for the specific change |
| Opening gas compensation | 0.001 ETH worth of WETH at the core; native ETH supplied through the raw-ETH zapper route |
| Stability Pool interest share | 75%; remaining 25% goes to governance |
| Stability Pool withdrawal floor | At least 1 FUSD must remain in the entire pool, including zero-amount claim/compound calls that use `withdrawFromSP` |

In normal mode, opening/adjustments must satisfy the required resulting branch TCR. Below CCR, the checked source allows debt increases only if the resulting TCR recovers to CCR; collateral withdrawals need debt repayment at least equal to their oracle value. Do not reduce this to an individual LTV test. Closure also has a resulting-TCR check while the branch is not shut down.

If asked for Max, compute the highest fee-inclusive amount allowed by all applicable individual, branch, balance, liquidity, and precision constraints at the snapshot. Do not replace Max with an arbitrary safety haircut. Explain separately that borrowing at the boundary leaves little or no price/interest buffer, and refresh immediately before execution.

Lower rates reduce interest cost but move a position toward the front of the redemption queue. Redemptions reduce both debt and collateral; they are not liquidations. Leverage magnifies losses as well as gains. SP deposits can lose FUSD principal in exchange for liquidation collateral; historical APR and liquidation discounts are not guaranteed profit. FUSD's peg and solvency are not guaranteed. The documentation says an audit is in progress, not completed.

## Workflow by intent

### Inspect a wallet or position

Use `openPositions(owner: Address!)` to discover indexed positions, then confirm each relevant position onchain. Read `getLatestTroveData`, not just the recorded `Troves` debt. Include ownership, status, complete debt, collateral, rate, batch, permissions, price/pause/shutdown state, and snapshot block. Graph lag or an empty indexed result does not prove a position does not exist.

### Open or manage a loan

Load the contract reference. Choose **direct BorrowerOperations** or a **verified zapper** explicitly. Direct opening spends SPY and WETH; raw-ETH opening spends SPY and exactly the gas compensation in native ETH. They are not interchangeable calls.

Quote the correct fee helper, resolve rate-order hints, and prepare explicit owner/index/manager/receiver parameters. The owner and recipient of newly minted FUSD can differ: direct opening mints to the caller. For an ordinary self-owned direct loan, use the intended owner and explicit management choices; zero add-manager allows third parties to add collateral/repay, while zero remove-manager grants no third-party withdrawal power.

For partial repayment, quote an amount that retains minimum debt; core calls cap excess repayment rather than necessarily reverting, so verify the actual amount executed. For full repayment use `closeTrove` and current entire debt, respecting its branch-TCR and last-trove restrictions. Direct core repayment/closure burns caller FUSD without ERC-20 approval. A zapper that pulls FUSD via `transferFrom` needs its own allowance. Direct closure returns WETH compensation; a compatible raw-ETH zapper unwraps it.

For batched positions, inspect batch-specific entry points and fee/buffer requirements rather than calling an individual rate-change method.

### Earn

Read the current compounded deposit, current/pending yield, collateral gains, stashed collateral, and pool total. Choose claim versus compound explicitly. The direct StabilityPool deposit uses the authorized FUSD `sendToPool` mechanism, not a user ERC-20 allowance. Use the reference's exact `_doClaim` semantics and distinguish a current deposit from stashed gains after exit.

### Redeem or liquidate

Normal redemption goes through CollateralRegistry, or RedemptionHelper for per-branch minimum collateral protection. Simulate the requested amount and iteration limit; the result can be partial. Urgent redemption is a separate shutdown-only TroveManager operation. Batch liquidation is permissionless but is still a state-changing financial operation requiring user authorization. Do not call internal protocol hooks such as pool `offset` or TroveManager `on*` methods.

### Leverage or receive USDG

Load the zapper section. Docs describe 1.1x–6x Leverage as an application offering, not an unrestricted protocol guarantee. Verify the zapper, exchange, flash-loan provider, tokens, decimal scales, liquidity, fee ceiling, and minimum outputs. USDG borrowing still creates **FUSD debt**. The bundled docs manifest omits zapper/exchange/USDG addresses: discover trusted deployment configuration before signing; do not invent them.

## Submit and verify

Before a broadcast, present a compact transaction summary: network, sender, target/function, amounts, native value, recipients, approvals/delegations, fee/slippage limits, and expected debt/collateral changes. Execute only within the user's authorization.

After submission:
1. Record the transaction hash and track a receipt, status, block number/hash, and the appropriate confirmation/finality policy. Pending, replaced, cancelled, reverted, and confirmed are different outcomes.
2. Decode relevant logs and read state after confirmation. Verify the intended owner/trove status, collateral/debt changes, token movements, remaining allowances, and permissions. Success status alone is not proof the intended action occurred.
3. Confirm indexer catch-up using `extensions.florinIndexedBlock` relative to the receipt block. Cache bypass does not bypass indexing delay.
4. Report actual executed amounts and any partial redemption, remaining debt, stashed rewards, or residual approvals. Never report a quote/simulation as a completed transaction.
5. If confirmation times out, inspect the original hash and replacement nonce before considering resubmission. Never duplicate a possibly successful loan or deposit just because the UI has not updated.

## Common pitfalls

- Treating all methods of a zapper as implemented: the inspected USDGZapper has no-op compatibility methods. Check implementation and postconditions.
- Sending native ETH to the nonpayable core opening call, or approving ActivePool instead of the contract that actually pulls SPY.
- Treating a normal market pause as branch shutdown, or interpreting the pause matrix as a guarantee that issuer-paused token transfers succeed.
- Using cached graph prices, a fixed weekly calendar, or the absence of an error banner as a live market-status check.
- Raising leverage, fee ceilings, allowances, or slippage to hide a failing simulation without renewed user approval.
- Transferring a Trove NFT and assuming borrower managers or rate delegates were reset.

## Verification checklist

- Correct chain and verified deployment/ABI; correct branch index and token units.
- Coherent onchain snapshot, live ownership, permissions, price, market status and shutdown.
- Complete debt and fee bounds; individual, batch, branch and pool constraints respected.
- Correct spender and native value for the selected route; no unnecessary approvals.
- Exact transaction simulation and user authorization before signing/broadcast.
- Receipt plus expected state/log changes verified; graph freshness reported separately.
