# Sources, scope, discrepancies and failures

## Provenance

This skill was authored from the RST documentation in `/c/f/florin.so/docs/`, including every FAQ, the risk disclosure, use cases, developer API, deployment addresses, market calendar and common errors. Contract interaction details were checked against relevant implementations/interfaces in `/c/f/florin-contracts/contracts/src/`.

Repository snapshots inspected:
- `florin.so`: `fbf15ec8d3b0b6a5b9e4103e78f8bbce0d9052ff`
- `florin-contracts`: `f28f573cc048f50f9ec530530cf4824a79272b76`

These are source provenance, **not deployment attestations**. No live RPC verification, permit signing or financial transaction was performed while authoring. Refresh deployment information and verify the actual implementation/ABI before executing. The bundled JSON is an exact copy of `docs/downloads/robinhood-testnet.json`, not an independently discovered network.

## Documentation map

Public URLs are the docs site's paths; local source paths are relative to `/c/f/florin.so/docs/`.

| Topic | Local sources | Public source |
| --- | --- | --- |
| Overview and token terminology | `index.rst`, `florin-101.rst`, `faq/what-is-florin.rst`, `faq/what-is-fusd.rst` | https://docs.florin.so/florin-101/ |
| Deployments | `deployment-addresses.rst`, `downloads/robinhood-testnet.json` | https://docs.florin.so/deployment-addresses/ |
| Indexed queries, units, cache policy, schedule encoding | `developers.rst` | https://docs.florin.so/developers/ |
| Pause availability and fork differences | `how-does-florin-differ-from-liquity.rst` | https://docs.florin.so/how-does-florin-differ-from-liquity/ |
| Schedule limitations | `market-hours-interactive-calendar.rst`, `faq/what-happens-during-weekends-and-market-holidays.rst` | https://docs.florin.so/market-hours-interactive-calendar/ |
| Costs, opening, limits, rate choice, repayment | Corresponding `faq/how-*.rst` and `faq/what-does-it-cost-to-use-florin.rst` | https://docs.florin.so/faq/ |
| Leverage, liquidation and redemption | Corresponding `faq/what-is-*.rst`, `usecases.rst` | https://docs.florin.so/usecases/ |
| Earn | `faq/how-can-i-earn-with-florin.rst`, `usecases.rst` | https://docs.florin.so/faq/how-can-i-earn-with-florin/ |
| Safety, governance, issuer, oracle, economic risks | `risk-disclosure.rst`, `faq/what-are-the-risks-of-using-florin.rst` | https://docs.florin.so/risk-disclosure/ |
| Operational failures and limits | `common-errors.rst` | https://docs.florin.so/common-errors/ |
| Test tokens and wallets | `faq/can-i-try-florin-without-real-funds.rst`, `faq/what-wallet-do-i-need.rst` | https://docs.florin.so/faq/can-i-try-florin-without-real-funds/ |
| Audit status | `audits.rst`, `risk-disclosure.rst` | https://docs.florin.so/risk-disclosure/ |

`agent-skill.rst` was an empty landing-page stub at authoring. `media-kit.rst` contains brand assets and USDG-oriented marketing boilerplate, not a separate debt-token specification. The old Multiply FAQ redirects to Leverage. Neither brand copy nor illustrative fee-free examples are transaction formulas. The docs also publish a combined `/agents.rst` via `build_agents.py`; its contents can lag local edits until the site is rebuilt.

Testnet resources documented by the project:
- ETH faucet: https://faucet.testnet.chain.robinhood.com/
- SPY faucet: https://faucet.florin.so (docs say 100 testnet SPY once every two hours; not a guarantee of current service availability)
- Docs support chat; general contact via https://t.me/florin_agent_bot

The docs describe testnet tokens as having no value. Do not silently use a real-money/mainnet deployment as a fallback if faucets or testnet RPC fail.

## Contract source map

All paths below are relative to `/c/f/florin-contracts/contracts/src/`:

| Concern | Files to inspect |
| --- | --- |
| Thresholds, fee periods, units | `Dependencies/Constants.sol`, deployed branch parameter getters |
| Borrower operations and token movement | `BorrowerOperations.sol`, `Interfaces/IBorrowerOperations.sol` |
| Current positions, state enum, liquidation, urgent redemption | `TroveManager.sol`, `Interfaces/ITroveManager.sol`, `Types/LatestTroveData.sol` |
| Managers and receiver resolution | `Dependencies/AddRemoveManagers.sol`, `Interfaces/IAddRemoveManagers.sol` |
| Asset/branch wiring | `AddressesRegistry.sol`, `Interfaces/IAddressesRegistry.sol`, `CollateralRegistry.sol` |
| Fees and insertion ordering | `HintHelpers.sol`, `Interfaces/IHintHelpers.sol`, `SortedTroves.sol`, `Interfaces/ISortedTroves.sol` |
| FUSD permissions and pool accounting | `BoldToken.sol`, `StabilityPool.sol`, `Interfaces/IStabilityPool.sol` |
| Redemption quotes and output protection | `RedemptionHelper.sol`, `Interfaces/IRedemptionHelper.sol`, `Interfaces/ICollateralRegistry.sol` |
| Oracle return shape and schedule | `Interfaces/IPriceFeed.sol`, `PriceFeeds/SPYPriceFeed.sol`, `PriceFeeds/RobinhoodPriceFeedBase.sol` |
| Raw-ETH gas compensation and collateral-funded close | `Zappers/GasCompZapper.sol`, `Zappers/BaseZapper.sol`, `Zappers/Interfaces/IZapper.sol` |
| Leverage | `Zappers/LeverageSPYZapper.sol`, `Zappers/Interfaces/ILeverageZapper.sol` |
| FUSD-to-USDG output | `Zappers/USDGZapper.sol`, the verified exchange implementation |

Read source and matching ABI rather than editing generated bindings/artifacts. Existing `contracts/out` ABI files can help tooling, but their presence does not prove they match either the current source or a deployment.

## Important distinctions and source/documentation differences

1. **Minimum debt:** common-errors/FAQ describe at least 1,000 FUSD of borrowing. BO `_openTrove` checks `entireDebt = debtIncrease + upfrontFee` against `MIN_DEBT`. Preserve the app rule when reproducing app behavior; don't describe it as an identical borrowed-principal-only core check.
2. **SP deposit floor:** common-errors describes deposits bringing pool total to 1 FUSD. The inspected `provideToSP` only requires positive top-up; `_updateYieldRewardsSum` leaves yield pending below 1 FUSD. `withdrawFromSP` explicitly requires the resulting pool total to remain at least 1 FUSD. This includes zero-principal reward operations using that entry point. Do not invent a deposit-side core revert or promise unrestricted withdrawals.
3. **Safety mode:** risk disclosure simplifies below-CCR behavior to blocking new debt. BO `_requireValidAdjustmentInCurrentMode` permits a debt increase that restores resulting TCR to CCR, while enforcing collateral-repayment and ICR rules. A UI policy can be narrower. Compute and simulate the actual operation rather than inferring capacity from the summary.
4. **Closing during pause:** enabled means no stock-market pause prohibition, not unconditional success. BO close requires resulting TCR at least CCR while not shut down. Token transfer restrictions and sufficient FUSD still matter.
5. **Issuer pause versus protocol pause:** the pause table says adding collateral, close, SP and liquidation are enabled. The risk disclosure also says issuer-paused SPY cannot move. Both can be true: the protocol gate allows an operation whose required token transfer then fails. Simulate; do not promise completion during every type of pause.
6. **Paused pricing:** the risk disclosure describes use of the last pre-pause price. The inspected `SPYPriceFeed.fetchPrice()` first calls `fetchPriceNoPauseCheck()`, which can update `lastGoodPrice`, then sets the pause flag. Do not assume the value is frozen exactly at market close. Decode the live response and report price freshness/limitations. Normal oracle round staleness and sequencer-liveness checks are not interchangeable.
7. **Gas compensation:** FAQ describes an ETH deposit/refund. Core BO actually transfers WETH; GasCompZapper wraps/unwraps native ETH. Leave native ETH for network gas regardless of WETH holdings.
8. **Token naming:** marketing mentions borrowing USDG, but the swap route creates FUSD debt and delivers USDG output. USDG is not accepted as direct FUSD repayment. Solidity retains BOLD names.
9. **Zapper completeness:** local USDGZapper contains unimplemented compatibility methods and two permit-swap overloads, only one of which executes the swap flow. A matching method name or successful receipt is not enough; verify the tuple and state changes.
10. **Deployment gaps:** docs provide no RPC/chain ID, zapper addresses, exchange/flash provider addresses, USDG address or permit domain. Obtain trusted configuration before using these routes. The graph endpoint is not an EVM RPC.
11. **Audit:** `audits.rst` ends with unfinished “Florin was audited by”; `risk-disclosure.rst` explicitly says an audit is in progress. Do not claim a completed audit or name an auditor without newer evidence.
12. **Repayment capping:** common-errors describes too-large partial repayments as failures. Core BO caps debt decrease to the amount above `MIN_DEBT`, so a successful call may repay less than requested. GasCompZapper pulls the requested amount first and returns leftovers; this changes required wallet balance/allowance. Inspect actual effects.
13. **Redemption quote versus execution:** the branch redeemability getter checks TCR/shutdown, not market pause. Registry/helper routing can allocate to a paused branch whose redemption then reverts the entire call. A helper quote is not a successful exact-transaction simulation.
14. **Last trove:** TM prevents owner closure of the last remaining trove before shutdown and prevents liquidation of the last trove even after shutdown. The simplified exit descriptions omit this restriction.
15. **Illustrations:** the 101/use-case examples omit or simplify fees. Liquidation/redemption explanations describe economic intent, not guaranteed fills, returns, constant prices, or proof of solvency. Use current quotes and receipts for amounts.

If source and the actual deployment differ, stop execution until the correct ABI and behavior are established. Do not silently resolve uncertainty by choosing whichever version permits the transaction.

## Risk context to include when relevant

SPY issuer actions can pause transfers and rebase balances for corporate actions. Chain/sequencer and oracle failures can delay actions or shut down a market. Market reopening gaps can liquidate multiple positions at once; SP liquidation collateral can be worth less than the FUSD offset. FUSD holders bear aggregate collateral/solvency risk, whereas SP accounting is branch-specific. A stablecoin target price is not guaranteed redemption availability or solvency.

Docs describe immutable core contracts, an upgradeable governance contract, configurable market schedules/new branches, no governance token at launch, and seven-day governance timelocks. These are descriptive context, not permission to queue/execute admin calls. NFT transfers do not clear trove managers/delegations, and a seller can alter a position before transfer: re-read state and permissions.

## Failure handling

| Symptom | Correct response |
| --- | --- |
| Wallet 4001 / rejected permit | Respect cancellation; earlier approvals may already have confirmed. Do not silently change route or retry signing. |
| Wallet 4100 / account mismatch | Reauthorize the intended account and recheck sender; never substitute another account. |
| Unknown/wrong network or 4902 | Verify trusted chain configuration. Do not invent RPC settings. |
| Balance, quote, oracle, snapshot unavailable | Mark unknown and stop preparation. Refresh coherent reads; do not treat as zero or reuse stale limits. |
| `StockPaused()` / `StockMarketPaused()` | Check current pause and operation rules. Offer only genuinely permitted risk-reduction paths; issuer transfers may still fail. |
| New oracle failure / shutdown | Re-read branch state; don't force ordinary borrowing or treat shutdown as a calendar pause. |
| `TCRBelowCCR()` / collateral-ratio failure | Recompute complete debt, fees, branch totals, price, and batch buffer. Additional collateral is not a guarantee of branch capacity. |
| `UpfrontFeeTooHigh()` | Refresh quote; ask for acceptance of a changed ceiling rather than removing it. |
| Minimum debt / invalid partial repayment | Quote within the remaining-debt limit or use permitted full close. Core caps excess repayment; verify actual execution. A UI may instead reject the input. |
| `ZeroAdjustment()` | Verify intended nonzero change and flags; don't submit a meaningless transaction. |
| `CollWithdrawalTooHigh()` | Refresh collateral and allowed withdrawal; use close for a full exit if permitted. |
| Insufficient FUSD to close | Read entire debt including accrued components; USDG is not a substitute. Keep native gas available. |
| Pool floor / reward claim revert | Read compounded deposit, stored deposit, pool total, gains/stashed gains and claim mode. |
| Unsupported permit domain/deployment | Stop signing. Verify domain/network/spender/code. Don't grant more approvals to bypass it. |
| Insufficient swap/flash liquidity | Fresh quote or smaller authorized action; more gas/allowance cannot create liquidity. |
| Minimum output not met | Requote; don't erase slippage/minimum collateral protection without renewed authorization. |
| Hint lookup failure | Check RPC workload and exact branch/rate. Do not confuse lookup resources with transaction gas. |
| Unknown error selector | Decode with matching target/dependency ABI or inspect simulation trace; preserve exact revert data for diagnosis. Don't repeatedly broadcast. |
| Timeout / replacement / cancellation | Check original and replacement receipt/nonce before retrying; pending is not failure. |
| Confirmed but missing in graph | Verify onchain result, then ingestor block/cache state; do not duplicate successful action. |

For support, provide network, intended operation, public sender/target, exact error, and transaction hash where available. Never disclose private keys, seed phrases, account secrets, permit signatures or a full browser-storage export.

## Maintenance

When contracts or docs change, recheck public method signatures and tuple order, spender/receiver flows, constants versus deployed getters, schedule semantics, pause/shutdown conditions, stubs/overloads, and indexer cache policy. Refresh the JSON snapshot from the canonical docs download, not by manually editing individual addresses in prose. Keep discrepancies explicit until the source or documentation is reconciled. Record new provenance after revalidation.
