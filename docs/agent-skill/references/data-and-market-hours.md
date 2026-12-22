# Indexed data and market hours

Primary sources: `docs/developers.rst`, `docs/market-hours-interactive-calendar.rst`, `docs/how-does-florin-differ-from-liquity.rst`, and `contracts/src/PriceFeeds/SPYPriceFeed.sol`.

## GraphQL

Endpoint: `https://graph.superposition.so/robinhood-testnet/florin`.

Use POST with `Content-Type: application/json`. Check both HTTP status and GraphQL `errors`; HTTP 200 alone does not establish a successful query. Inspect `extensions.florinIndexedBlock` for the ingestor block. Preserve unknown/missing/error states instead of substituting zero.

### Borrowing totals

```sh
curl --fail-with-body --silent --show-error \
  https://graph.superposition.so/robinhood-testnet/florin \
  -H 'Content-Type: application/json' \
  -d '{"query":"query BorrowDetails { borrowDetails { collateral { name } avgRatePa deposited debtIssued } }"}'
```

`deposited` and `debtIssued` are raw 18-decimal integer strings. `avgRatePa` is a display-ready percentage string. The collateral name is a label, not a verified contract address.

### Stability Pool metrics

```graphql
query EarnRewards {
  earnRewards {
    collateral { name }
    apr7dAvg
    apr24hAvg
    poolSize
    coverage
  }
}
```

`poolSize` is a raw 18-decimal integer string. APR and coverage are display-ready percentage strings; APR is historical, not promised yield.

### Positions for a wallet

```graphql
query OpenPositions($owner: Address!) {
  openPositions(owner: $owner) {
    troveId
    troveManager
    owner
    debt
    collateral
    stake
    annualInterestRate
    interestBatchManager
  }
}
```

Supply `variables.owner` as the wallet to inspect. `troveId` must remain a string or bigint. Debt, collateral and stake are raw 18-decimal integer strings; annual rate is a display-ready percentage. Batch manager can be null. Pair the ID with its TroveManager and verify live ownership/status. Newly confirmed loans may be missing until indexing catches up.

### APR history

```graphql
query StabilityPoolApr {
  stabilityPoolApr
}
```

Returns SPY pool APR values for the last 30 days as a list of display-ready percentage strings, not objects. There are no timestamps: do not infer exact date labels or attach a nested selection set.

### Market schedule

```sh
curl --fail-with-body --silent --show-error \
  https://graph.superposition.so/robinhood-testnet/florin \
  -H 'Content-Type: application/json' \
  -d '{"query":"query MarketHours($priceFeed: Address!) { marketHours(priceFeed: $priceFeed) { stockMarketWord holidayWords { key newValue } } }","variables":{"priceFeed":"0xb7dc3a2596e9a0571b6e104d2f1a3d35b0653862"}}'
```

The input is the **price-feed contract**, not the SPY token. The result is a current indexed snapshot, not historical availability or live pause state.

- `stockMarketWord`: nullable unsigned decimal string. Null means no weekly update indexed; `"0"` means closed all week.
- `holidayWords`: latest update per key, sorted by key, with decimal-string `key` and `newValue`. Zero updates clear closures and remain in results.
- Same-block updates follow ingestion order. Missing holiday metadata does not establish an official calendar for another year.

## Cache freshness is not chain freshness

Documented middleware policy, keyed by **case-sensitive operation name**, not root field:

| Operation | Fresh TTL | Additional stale-while-revalidate |
| --- | --- | --- |
| BorrowDetails | 3600 seconds | 60 seconds |
| EarnRewards | 3600 seconds | 60 seconds |
| OpenPositions | 10 seconds | 10 seconds |
| Markets | 60 seconds | 30 seconds |
| StabilityPoolApr | Not allowlisted | None |

`Markets` is listed as a cache policy, not a complete query schema. Do not invent its fields. The docs do not specify a MarketHours cache policy.

Add `Cache-Control: no-cache` for an origin read. It does not force the ingestor to catch up. Anonymous/unlisted operations, mutations, subscriptions, batched requests, persisted-query extensions, authenticated/cookie/API-key requests, and explicit bypass headers do not use this shared cache under the documented policy. With multiple operations, supply JSON `operationName` explicitly.

The full payload and variables, method, path and relevant headers participate in the cache key; different wallets do not share one result just because they use `OpenPositions`.

Inspect headers using `curl -i`:
- `X-GraphQL-Cache`: HIT, STALE, MISS, BYPASS, or ERROR. MISS does not guarantee storage succeeded.
- `X-GraphQL-Cache-TTL`: fresh window only.
- `Age`: elapsed time from origin fetch start.

POST responses intentionally carry `Cache-Control: private, no-store` for downstream/browser caches; this does not disable the middleware's own body-aware cache. After a transaction, verify its receipt first, then compare the indexed block with its receipt block. Never retry a successful write to make cached totals change.

## Decode the schedule

The weekly word contains seven 12-bit **open** windows, Sunday first. Convert the full word with `BigInt`, never JavaScript `Number`.

```javascript
const word = BigInt(stockMarketWord); // only after checking it is non-null
const slot = (word >> BigInt(12 * dayIndex)) & 4095n;
const start = Number(slot & 63n);
const duration = Number((slot >> 6n) & 63n);
const disableDST = (word & (1n << 84n)) !== 0n;
```

`start` and `duration` are half-hours from exchange-local midnight. A day is open only when duration is nonzero and `start <= halfHour < start + duration`. Windows do not wrap into the next day. Converting the masked small fields to Number is safe; converting the full word is not.

Bit 84 disables daylight saving. If set, use UTC−05:00 year-round. Otherwise use US Eastern Time, with DST starting on the second Sunday of March at 07:00 UTC and ending on the first Sunday of November at 06:00 UTC. Derive weekday, date and half-hour from exchange time, not the viewer's timezone.

Holiday keys are `(month << 5) | day`, month 1–12, day 1–31, **without a year**. Each holiday value has the same six-bit start/six-bit duration encoding, but describes a **closed** interval. It only subtracts from the weekly open interval. Missing keys or duration zero remove no time; `3072` closes all 48 half-hours. Endpoints are exclusive; 48 is following midnight. Bits beyond the defined fields are ignored by the inspected contract.

Current holiday keys recur each year until updated or cleared. Do not label another year's dates with official holiday names or historical availability based on this snapshot. Merge consecutive closed half-hours for calendar events and retain an explicit unavailable/error state if data cannot be loaded.

The FAQ describes a Sunday 20:00–Friday 20:00 Eastern baseline. Governance can update it. Use the actual word and holidays for a calendar; use **onchain `isStockPaused()`** for present action eligibility. Token-level pauses can block activity even during a scheduled open window.

## Market pause operation matrix

This is the documented **protocol pause gate**, not a guarantee of success. All normal ownership, debt, branch TCR, liquidity, oracle and token-transfer restrictions still apply. In particular, issuer-paused SPY may prevent transfers even for operations that the protocol pause gate allows.

| Operation | While market paused |
| --- | --- |
| Open a trove | Disabled |
| Add collateral | Allowed by pause gate |
| Withdraw collateral | Disabled |
| Borrow more FUSD | Disabled |
| Repay FUSD | Allowed by pause gate |
| Combined adjust | Only `isCollIncrease && !isDebtIncrease` |
| Adjust zombie trove | Disabled |
| Individual rate change | Allowed by pause gate |
| Close | Allowed by pause gate; other close restrictions remain |
| Apply pending debt | Allowed by pause gate |
| Set batch rate / join, remove or switch batch manager | Allowed by pause gate; respective method constraints remain |
| Batch liquidation | Allowed by pause gate |
| Ordinary collateral redemption | Disabled for paused collateral |
| Urgent redemption | Allowed by pause gate, but requires branch shutdown |
| Stability Pool operations | Allowed by pause gate; pool floor and token transfers still apply |

Pause, safety mode below CCR, and branch shutdown are separate states. A calendar does not establish any of them except scheduled closure. For shutdown, read BO `hasBeenShutDown()` / TM `shutdownTime()` and simulate the specific supported exit operation.
