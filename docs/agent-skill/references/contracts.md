# Contract calls and token flows

Source root: `/c/f/florin-contracts/contracts/src/`. Signatures below are checked against this checkout; verify the deployed ABI before sending. `BOLD` names mean FUSD. Amounts/rates are raw fixed-point integers unless stated otherwise. Abbreviations: BO = BorrowerOperations; TM = TroveManager; SP = StabilityPool.

## Deployment discovery and read-only calls

Start with [the address snapshot](robinhood-testnet.json). The authoritative docs copy is `/c/f/florin.so/docs/downloads/robinhood-testnet.json`. It has `shared` and `branches.SPY` objects, but no chain ID, RPC URL, WETH, or zapper addresses.

Relevant getters:

| Contract | Reads |
| --- | --- |
| CollateralRegistry | `totalCollaterals()`, `getToken(uint256)`, `getTroveManager(uint256)`, `boldToken()` |
| AddressesRegistry | `collToken()`, `borrowerOperations()`, `troveManager()`, `troveNFT()`, `stabilityPool()`, `priceFeed()`, `activePool()`, `defaultPool()`, `gasPoolAddress()`, `collSurplusPool()`, `sortedTroves()`, `collateralRegistry()`, `boldToken()`, `WETH()` |
| BO | `MCR()`, `CCR()`, `SCR()`, `BCR()`, `hasBeenShutDown()`, `interestBatchManagerOf(uint256)`, `getInterestIndividualDelegateOf(uint256)`, `addManagerOf(uint256)`, `removeManagerReceiverOf(uint256)` |
| TM | `shutdownTime()`, `getTroveStatus(uint256)`, `getLatestTroveData(uint256)`, `getCurrentICR(uint256,uint256)`, `getEntireBranchDebt()`, `getEntireBranchColl()` |
| TroveNFT | `ownerOf(uint256)`; ownership reads can revert for nonexistent/burned tokens |
| Token | `decimals()`, `balanceOf(address)`, `allowance(address,address)` |
| SPYPriceFeed | `isStockPaused()`, `lastGoodPrice()`, `stockMarketHoursWord()`, `holidayWords(uint256)`, `isStockMarketNonMarketHours(uint256)` |

TM status enum: `0 nonExistent`, `1 active`, `2 closedByOwner`, `3 closedByLiquidation`, `4 zombie`. A zombie is not automatically a liquidated or closed position. Normal active-only methods and zombie adjustment are different paths.

`getLatestTroveData(uint256)` returns one tuple, in this order:

```solidity
(uint256 entireDebt,
 uint256 entireColl,
 uint256 redistBoldDebtGain,
 uint256 redistCollGain,
 uint256 accruedInterest,
 uint256 recordedDebt,
 uint256 annualInterestRate,
 uint256 weightedRecordedDebt,
 uint256 accruedBatchManagementFee,
 uint256 lastInterestRateAdjTime)
```

Use `entireDebt` and `entireColl` for execution planning. Do not add the separately returned accrued fields again. `recordedDebt` and the raw `Troves` getter are not substitutes for complete live debt.

`fetchPrice()` and `fetchRedemptionPrice()` return one `(uint256 lastGoodPrice,bool oracleDown,bool stockPaused)` tuple. They are **non-view**: call through `eth_call` for a quote, not an onchain multicall that requires STATICCALL. State changes in an `eth_call` simulation do not persist. `fetchPriceNoPauseCheck()` returns `(uint256,bool)` but is not a way to bypass operation-level pause restrictions.

### Read-only Foundry examples

Examples assume the variables named below are already populated from verified configuration. They intentionally do not set an RPC, chain ID, signer, or transaction amounts. Commands are simple invocations usable from common shells, including rc when variables have already been assigned appropriately.

```text
cast chain-id --rpc-url "$RPC_URL"
cast code "$BORROWER_OPERATIONS" --rpc-url "$RPC_URL"
cast call "$COLLATERAL_REGISTRY" 'totalCollaterals()(uint256)' --rpc-url "$RPC_URL" --block "$BLOCK"
cast call "$COLLATERAL_REGISTRY" 'getToken(uint256)(address)' "$COLL_INDEX" --rpc-url "$RPC_URL" --block "$BLOCK"
cast call "$COLLATERAL_REGISTRY" 'getTroveManager(uint256)(address)' "$COLL_INDEX" --rpc-url "$RPC_URL" --block "$BLOCK"
cast call "$ADDRESSES_REGISTRY" 'WETH()(address)' --rpc-url "$RPC_URL" --block "$BLOCK"
cast call "$PRICE_FEED" 'isStockPaused()(bool)' --rpc-url "$RPC_URL" --block "$BLOCK"
cast call "$PRICE_FEED" 'fetchPrice()((uint256,bool,bool))' --rpc-url "$RPC_URL" --block "$BLOCK"
cast call "$TROVE_NFT" 'ownerOf(uint256)(address)' "$TROVE_ID" --rpc-url "$RPC_URL" --block "$BLOCK"
cast call "$TROVE_MANAGER" 'getLatestTroveData(uint256)((uint256,uint256,uint256,uint256,uint256,uint256,uint256,uint256,uint256,uint256))' "$TROVE_ID" --rpc-url "$RPC_URL" --block "$BLOCK"
cast call "$STABILITY_POOL" 'getCompoundedBoldDeposit(address)(uint256)' "$OWNER" --rpc-url "$RPC_URL" --block "$BLOCK"
```

For exact-call simulation, use `cast call "$TARGET" --data "$CALLDATA" --from "$SENDER" --value "$VALUE_WEI" --rpc-url "$RPC_URL" --block "$BLOCK"`; then `cast estimate` with the same sender/target/data/value. Prepare calldata using the matching ABI. Do not send transactions merely to discover a return value.

## Approval and asset-flow matrix

| Route | Caller funds / spender | Destination or result |
| --- | --- | --- |
| Direct BO opening | SPY and WETH allowances to BO; native ETH only for network gas | BO pulls SPY to ActivePool, WETH gas compensation to GasPool; FUSD minted to caller, NFT to specified owner |
| Direct BO add collateral | SPY allowance to BO | Caller SPY to ActivePool, collateral credited to trove |
| Direct BO repay / close | Caller FUSD balance; no ERC-20 allowance | Authorized core burns caller FUSD; close releases SPY and WETH to resolved receiver |
| GasCompZapper opening | SPY allowance/validated permit to zapper; exactly 0.001 native ETH | Zapper wraps ETH, funds core loan, forwards borrowed FUSD to caller |
| GasCompZapper repayment / close | FUSD allowance to zapper | Zapper pulls FUSD before core burn; raw-ETH close unwraps compensation |
| SP deposit | Caller FUSD balance; no ERC-20 allowance to SP | SP uses authorized `boldToken.sendToPool` |
| Direct registry redemption | Caller FUSD balance; no helper allowance | Registry burns actual redeemed FUSD; collateral goes to redeemer |
| RedemptionHelper | FUSD allowance to helper | Helper pulls FUSD, calls registry, checks branch minimums, sends collateral and unused FUSD back |
| Leverage / USDG opening | SPY approval to verified route; native gas compensation | Borrowed FUSD is swapped, not necessarily delivered to caller |

Approve only the required amount/spender after reviewing any existing allowance. Never directly transfer tokens to a pool as a substitute for its accounting method. A token approval, permit, position manager, and NFT approval are different permissions.

## Open a direct loan

Source: `BorrowerOperations.sol`, `Interfaces/IBorrowerOperations.sol`.

```solidity
openTrove(
    address owner,
    uint256 ownerIndex,
    uint256 collAmount,
    uint256 boldAmount,
    uint256 upperHint,
    uint256 lowerHint,
    uint256 annualInterestRate,
    uint256 maxUpfrontFee,
    address addManager,
    address removeManager,
    address receiver
) returns (uint256 troveId)
```

This is nonpayable. Fund and approve the registry's WETH for gas compensation, separately from SPY and native gas. Do not approve GasPool/ActivePool as the spender: BO performs `transferFrom`.

1. Verify owner, caller, recipient behavior and manager choices. BO mints FUSD to `msg.sender`, not `owner` or the management `receiver` field.
2. Select an unused owner index for the intended route. Trove IDs depend on caller, owner, and index; zapper routes also transform the index. Do not assume sequential NFT IDs or predict a zapper ID using the direct-call formula. Obtain the actual ID from confirmed opening logs/NFT mint.
3. Quote `HintHelpers.predictOpenTroveUpfrontFee(collIndex, borrowedAmount, interestRate)`.
4. Check `borrowedAmount + fee` against minimum debt and all resulting collateral constraints, including branch TCR. For app-compatible opening, maintain its 1,000 FUSD borrowed-amount floor too.
5. Resolve upper/lower hints, review the absolute fee ceiling, and simulate from the actual funding caller with `value=0` after approvals.
6. After confirmation, verify NFT owner and `getLatestTroveData`, including actual fee/debt, rather than relying on an offchain predicted ID or simulated return value alone.

Batched opening uses `openTroveAndJoinInterestBatchManager` with the struct in `IBorrowerOperations.sol`. It supplies an interest batch manager instead of an individual rate, has batch fee exposure and the MCR+BCR constraint. Load its full current tuple rather than converting the individual-open tuple by position.

## Hints and fee quotes

Source: `HintHelpers.sol`, `Interfaces/IHintHelpers.sol`, `SortedTroves.sol`.

```solidity
getApproxHint(uint256 collIndex, uint256 interestRate, uint256 numTrials,
              uint256 inputRandomSeed)
    returns (uint256 hintId, uint256 diff, uint256 latestRandomSeed)

findInsertPosition(uint256 annualInterestRate, uint256 prevId, uint256 nextId)
    returns (uint256 upperHint, uint256 lowerHint) // on branch SortedTroves

predictOpenTroveUpfrontFee(uint256 collIndex, uint256 borrowedAmount, uint256 interestRate)
predictAdjustTroveUpfrontFee(uint256 collIndex, uint256 troveId, uint256 debtIncrease)
predictAdjustInterestRateUpfrontFee(uint256 collIndex, uint256 troveId, uint256 newInterestRate)
// Each fee function above returns uint256.
```

Get an approximate hint with a bounded RPC workload, then resolve the exact position on the branch's SortedTroves, commonly using the approximate ID as both search starts. Validate returned ordering for the requested rate. For reinsertion/batch operations, account for the current trove/batch and simulate the final call. Stale or zero hints can cause expensive traversal; do not assume they are a reliable production fallback. A hint lookup RPC failure is not a transaction-gas setting.

Use batch-specific fee helpers for batch changes. A seven-day fee description is not a substitute for the protocol's average-rate calculation. Set the ceiling to an explicitly accepted amount; do not default to maximum uint256.

## Adjust, repay, change rates, close

Core signatures:

```solidity
addColl(uint256 troveId, uint256 collAmount)
withdrawColl(uint256 troveId, uint256 collAmount)
withdrawBold(uint256 troveId, uint256 boldAmount, uint256 maxUpfrontFee)
repayBold(uint256 troveId, uint256 boldAmount)
adjustTrove(uint256 troveId, uint256 collChange, bool isCollIncrease,
            uint256 debtChange, bool isDebtIncrease, uint256 maxUpfrontFee)
adjustZombieTrove(uint256 troveId, uint256 collChange, bool isCollIncrease,
                  uint256 boldChange, bool isDebtIncrease,
                  uint256 upperHint, uint256 lowerHint, uint256 maxUpfrontFee)
adjustTroveInterestRate(uint256 troveId, uint256 newAnnualInterestRate,
                        uint256 upperHint, uint256 lowerHint, uint256 maxUpfrontFee)
applyPendingDebt(uint256 troveId, uint256 lowerHint, uint256 upperHint)
closeTrove(uint256 troveId)
claimCollateral()
```

**Argument-order trap:** `applyPendingDebt` is lower-hint then upper-hint, unlike most of these methods. It is a transaction, not a read-only refresh.

- Debt increases charge an upfront fee. Use the adjust fee helper and include the ceiling in collateral checks.
- Core repayment caps the debt decrease to `max(entireDebt - MIN_DEBT, 0)` before checking the caller's FUSD balance. It can execute less than requested; a repayment capped to zero with no other change reverts as a zero adjustment. Quote the permitted amount explicitly and verify actual debt/token changes. GasCompZapper first pulls the full requested amount, so requires that balance/allowance and then returns leftovers. Do not emulate closure by repaying an arbitrary cached balance; call the close method with enough current FUSD.
- Zero-effect adjustments revert. Pause eligibility for combined adjustment depends on the flags, specifically `isCollIncrease && !isDebtIncrease`, even if one amount is zero.
- Individual rate changes require an active, unbatched trove and owner/interest-delegate authority. Inspect rate range/cooldown and quote fees; a batch-managed position requires batch-specific methods.
- Close can handle active/zombie open positions, burns current entire debt, and releases collateral and WETH. Before shutdown, its post-close branch TCR must still satisfy CCR, and it cannot close the branch's last remaining trove (`OnlyOneTroveLeft()`). A scheduled pause removes neither restriction. After shutdown the source permits owner closure of the final trove, subject to the other checks.
- `claimCollateral()` claims an owner's surplus from CollSurplusPool; it is not an SP reward claim. Read the owner's surplus first.
- Manager setters live in `Dependencies/AddRemoveManagers.sol`. Zero add-manager permits anyone to add/repay; set it to the owner to restrict those operations. Remove-manager also has add rights. A zero remove-manager with a nonzero receiver is invalid. Receiver resolution returns the owner when the configured receiver is zero or the caller is not the configured remove-manager; otherwise it returns the configured receiver. This includes the case where the owner is also that manager: an owner call can then pay the configured receiver.

## Stability Pool: Earn

Source: `StabilityPool.sol`, `Interfaces/IStabilityPool.sol`, `BoldToken.sol`.

Read at one block:

```solidity
getCompoundedBoldDeposit(address depositor) returns (uint256)
getDepositorCollGain(address depositor) returns (uint256)
getDepositorYieldGain(address depositor) returns (uint256)
getDepositorYieldGainWithPending(address depositor) returns (uint256)
stashedColl(address depositor) returns (uint256)
deposits(address depositor) returns (uint256 initialValue)
getTotalBoldDeposits() returns (uint256)
```

The initial deposit is not the withdrawable compounded balance. Pending-inclusive yield and current yield are alternative views, not numbers to add together.

| Intent | Call | Semantics |
| --- | --- | --- |
| Deposit and claim rewards | `provideToSP(amount, true)` | Positive FUSD top-up; sends FUSD yield and current/stashed SPY gains |
| Deposit and compound | `provideToSP(amount, false)` | FUSD yield added to deposit; collateral gains stashed |
| Withdraw and claim | `withdrawFromSP(amount, true)` | Withdraws up to compounded deposit and sends rewards |
| Withdraw but retain rewards | `withdrawFromSP(amount, false)` | Withdraws principal, compounds FUSD yield, stashes collateral |
| Claim with existing deposit record | `withdrawFromSP(0, true)` | No principal withdrawal; sends rewards, subject to pool floor |
| Compound with existing deposit record | `withdrawFromSP(0, false)` | Adds FUSD yield to deposit; does not convert SPY gains into FUSD |
| Claim stashed collateral after deposit record is zero | `claimAllCollGains()` | Requires no deposit record and positive stashed collateral |

`withdrawFromSP` requires a nonzero stored initial deposit, and the resulting pool total must be at least `1e18` FUSD. This includes claim/compound calls with amount zero. Do not blindly pass maximum uint256 for withdrawal: the global floor can make it revert.

The docs/app additionally require deposits to bring a below-floor pool to at least 1 FUSD. The inspected source's `provideToSP` enforces positive top-up but has no corresponding minimum-total require; rewards remain pending below the threshold. Preserve this distinction and use the documented app rule for app-compatible flows. See [sources](sources.md).

No ordinary ERC-20 approval is needed for direct SP deposits. Pool interest yield comes from borrowers; principal can be consumed by liquidation offsets. A successful claim can still fail when an issuer-level token pause prevents collateral transfer, so simulate the requested claim mode.

## Redemption and liquidation

Source: `CollateralRegistry.sol`, `RedemptionHelper.sol`, `TroveManager.sol` and interfaces.

Normal redemption:

```solidity
// CollateralRegistry:
redeemCollateral(uint256 boldAmount, uint256 maxIterations, uint256 maxFeePercentage)
getRedemptionRateForRedeemedAmount(uint256 redeemAmount) returns (uint256)

// RedemptionHelper; first two are non-view, intended for offchain eth_call:
simulateRedemption(uint256 boldAmount, uint256 maxIterationsPerCollateral)
truncateRedemption(uint256 boldAmount, uint256 maxIterationsPerCollateral)
    returns (uint256 truncatedBold, uint256 feePct, Redeemed[] redeemed)
// Redeemed = (uint256 bold, uint256 coll)
redeemCollateral(uint256 boldAmount, uint256 maxIterationsPerCollateral,
                  uint256 maxFeePct, uint256[] minCollRedeemed)
```

Prefer helper minimum-output protection when that deployment is verified. `minCollRedeemed` has one entry for every current registry branch in registry order, not just SPY. The helper requires FUSD allowance. Direct registry redemption burns caller funds without a helper transfer approval but lacks the helper's per-branch minimum collateral array.

Quote/truncate with the same iteration budget intended for execution. The fee can be based on attempted amount while the redeemed amount is smaller; do not assume the entire requested FUSD will redeem. Zero iteration limit means unbounded traversal in the inspected helper; use a deliberate bounded workload. Ordinary redemptions target low-interest positions and allocate by branch eligibility/outside debt, with a total-debt fallback. **Pause caveat:** the inspected `getUnbackedPortionPriceAndRedeemability()` checks TCR and shutdown but not stock pause. A paused branch can receive an allocation and its TM then reverts, failing the whole redemption. Helper quotes use the same pause-unaware getter and do not establish executability. Check every allocated branch's pause state and simulate the complete registry/helper call; do not assume paused branches are skipped.

Shutdown-only urgent redemption, on the selected TM:

```solidity
urgentRedemption(uint256 boldAmount, uint256[] troveIds, uint256 minCollateral)
```

Read shutdown state, current troves and last-price behavior, simulate and preserve minimum output. This is not a pause bypass for normal live borrowing markets.

Permissionless liquidation entry point:

```solidity
batchLiquidateTroves(uint256[] troveIds)
```

Use latest trove data and the protocol price, not graph figures, to identify eligibility, then simulate the exact batch. The last remaining trove cannot be liquidated, even after shutdown (`OnlyOneTroveLeft()`). Liquidation offsets SP FUSD first; remaining debt/collateral can be redistributed. Do not promise the simple FAQ's 105% collateral outcome for every case or treat price-gap collateral as guaranteed profit. Read receipt logs and actual balances. Calling SP `offset` directly is not the public liquidation route.

## Zappers, Leverage and USDG

These routes require deployment addresses **not included** in the bundled manifest. Stop at preparation until trusted configuration and matching code/ABI are available. Inspect `borrowerOperations()`, `troveManager()`, `boldToken()`, `WETH()`, `collToken()`, `exchange()`, and `flashLoanProvider()` as applicable. Verify exchange tokens, scales and liquidity, not just that code exists.

### GasCompZapper

```solidity
struct OpenTroveParams {
    address owner;
    uint256 ownerIndex;
    uint256 collAmount;
    uint256 boldAmount;
    uint256 upperHint;
    uint256 lowerHint;
    uint256 annualInterestRate;
    address batchManager;
    uint256 maxUpfrontFee;
    address addManager;
    address removeManager;
    address receiver;
}
struct PermitParams {
    uint256 value;
    uint256 deadline;
    uint8 v;
    bytes32 r;
    bytes32 s;
}
openTroveWithRawETH(OpenTroveParams params) payable returns (uint256)
openTroveWithRawETHPermit(PermitParams permit, OpenTroveParams params) payable returns (uint256)
closeTroveToRawETH(uint256 troveId)
closeTroveFromCollateral(uint256 troveId, uint256 flashLoanAmount, uint256 minExpectedCollateral)
```

Opening requires exactly `ETH_GAS_COMPENSATION`, wraps it, pulls SPY from caller, and forwards FUSD to caller. With a nonzero batch manager, the explicit annual rate must be zero. The zapper installs itself as core add/remove manager and receiver and maintains its own manager permissions. Subsequent zapper withdrawals require it still be the core receiver.

A permit must match the verified token domain, chain, owner, spender, nonce, amount and deadline. Use established wallet/library signing; do not bypass deployment/domain checks or silently replace a rejected permit with unlimited approval. An approval-based route is a separately reviewed choice.

`closeTroveToRawETH` pulls the current entire FUSD debt and unwraps the returned WETH compensation. Collateral-funded close flash-borrows collateral, swaps it to enough FUSD, closes the trove, repays the flash loan from released collateral and returns the remainder. Check eligibility, route permissions, liquidity and `minExpectedCollateral`; the app only offers this for supported positions.

### LeverageSPYZapper

Source: `Zappers/LeverageSPYZapper.sol`, `Zappers/Interfaces/ILeverageZapper.sol`.

`OpenLeveragedTroveParams` order is:

```text
owner:address, ownerIndex:uint256, collAmount:uint256,
flashLoanAmount:uint256, boldAmount:uint256,
upperHint:uint256, lowerHint:uint256, annualInterestRate:uint256,
batchManager:address, maxUpfrontFee:uint256,
addManager:address, removeManager:address, receiver:address
```

Entry points:

```solidity
openLeveragedTroveWithSPY(OpenLeveragedTroveParams params) payable
leverUpTrove(LeverUpTroveParams params)
// tuple: (uint256 troveId,uint256 flashLoanAmount,uint256 boldAmount,uint256 maxUpfrontFee)
leverDownTrove(LeverDownTroveParams params)
// tuple: (uint256 troveId,uint256 flashLoanAmount,uint256 minBoldAmount)
```

Opening pulls initial SPY, flash-borrows SPY, opens against initial plus effective flash collateral, and swaps the borrowed FUSD to repay the flash loan. Quote effective loan amount after fees and total exchange inventory needs, not just a nominal leverage multiple. For reductions, check that the resulting debt stays valid and that collateral withdrawal is permitted. Never call flash-loan callbacks directly.

### USDGZapper

Source: `Zappers/USDGZapper.sol`. USDG is output currency; debt remains FUSD.

The implemented opening route is `openTroveWithRawETHSwap(OpenTroveSwapParams)` or `openTroveWithRawETHPermitSwap(PermitParams,OpenTroveSwapParams)`. The swap struct is:

```text
owner:address, ownerIndex:uint256, collAmount:uint256,
boldAmount:uint256, usdgAmount:uint256,
upperHint:uint256, lowerHint:uint256, annualInterestRate:uint256,
batchManager:address, maxUpfrontFee:uint256,
addManager:address, removeManager:address, receiver:address
```

It wraps gas compensation, opens a FUSD loan and swaps FUSD for at least `usdgAmount` USDG, forwarding this swap's proceeds to the caller. Verify USDG decimals, exchange direction, quote price and liquidity. Keep the output minimum and fee ceiling explicit.

**Implementation trap:** the inspected contract also defines an `openTroveWithRawETHPermitSwap` overload using ordinary `OpenTroveParams` that returns zero. Its ordinary `openTroveWithRawETH`, adjustment, repayment, and close compatibility methods are also stubs. Do not select by method name alone or assume GasCompZapper methods work on USDGZapper. A receipt can succeed without an action. Use the implemented swap tuple for opening, and independently verify the core/authorized route for later management.
