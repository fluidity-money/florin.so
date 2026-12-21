# Opening-form property tests

Playwright and fast-check exercise the real `OpenPositionForm` in Chromium: malformed amounts, recovery, exact transaction units, bounds, and delayed quote/Max responses. Vite mounts the component with the production stylesheet and React StrictMode; it is not a full Next.js end-to-end test.

## Run

From the repository root:

```sh
npm ci
npx playwright install --with-deps chromium
npm run test:browser
```

The suite starts its own loopback-only fixture server on port 4179. Leave that port free. No wallet, private key, RPC credentials, GraphQL service, or `.env` file is needed. If the default Playwright browser cache is unwritable, choose a writable directory for both installation and execution:

```sh
env PLAYWRIGHT_BROWSERS_PATH=/tmp/florin-playwright npx playwright install chromium
env PLAYWRIGHT_BROWSERS_PATH=/tmp/florin-playwright npm run test:browser
```

| Variable | Default | Meaning |
| --- | --- | --- |
| `FC_RUNS` | `12` | Positive integer; generated cases per property, in addition to fixed regressions. |
| `FC_SEED` | `20261221` | Repeatable generator seed. Change it for additional exploration. |
| `FC_PATH` | unset | Shrink/replay path from a failure; use with the matching seed and a single `--grep` test. |
| `FC_TIMEOUT_MS` | `180000` | Playwright timeout per test, including generation and shrinking. Increase for larger runs. |
| `PLAYWRIGHT_BROWSERS_PATH` | Playwright default | Optional browser installation directory. |

A larger run:

```sh
env FC_RUNS=100 FC_SEED=481516 FC_TIMEOUT_MS=900000 npm run test:browser
```

`npm test` remains the existing Node suite. The release workflow runs `npm run test:browser` inside the required `Test-Npm` job and uploads failure artifacts for seven days. No nightly schedule or separate pull-request workflow is added.

## Replay a failure

fast-check prints the seed, minimized counterexample, shrink path and test name. Copy the reported values, for example:

```sh
env FC_SEED=20261221 FC_PATH='5:0' npm run test:browser -- --grep 'out-of-order quotes cannot authorize the newer input'
```

This is command syntax, not a known current failure. Keep the failing revision and dependencies: changing generator order or input semantics can change replay behavior. Leave `FC_RUNS` at least as large as the original run when replaying later cases.

Artifacts are under `test-results/opening-browser/`: a trace for each failing case/shrink attempt, fixture snapshots, and the minimized fast-check report. Every generated case, including every shrink attempt, gets a fresh browser context, query cache and fixture state. A subsequent run replaces the previous output directory; copy useful failures first. Open a retained trace with:

```sh
npx playwright show-trace /absolute/path/to/counterexample.zip
```

A per-test timeout can interrupt shrinking before it produces a minimal case. Increase `FC_TIMEOUT_MS` and replay. Turn confirmed failures into named deterministic regressions rather than relying solely on seeds.

## What runs for real

- The actual component, inputs, event handlers, React effects and React Query lifecycle.
- Production amount parsers, borrowing limits, capacity/Max solvers, USDG conversion and wiring checks.
- Transaction preparation, permit payload construction and viem ABI encoding.
- Browser input replacement, token toggles, Max clicks and submission.

Only external boundaries are replaced: the public RPC client, wallet provider, market-data/hooks, feature flags, account service, analytics and Next Link. HTTP requests outside the fixture origin are blocked and fail the test. Unknown RPC/wallet methods fail assertions. The wallet returns fixed dummy permit bytes (not a real signature) and always rejects `eth_sendTransaction`; there are no keys and nothing can be broadcast. The tests decode the captured transaction and check its destination, token units, collateral and native value using an independent decimal oracle.

The fixture is a small explicit contract-response table, not a chain emulator. It does not validate every RPC argument or reproduce contract execution. Most cases use a parity USDG price; a separate property varies the oracle price around parity. SPY balance is 100 and SPY price is 500. Extend these fixtures deliberately as additional protocol states become part of the test scope.

## Properties and regressions

- Malformed strings fail closed and the same form recovers after replacement with valid values.
- Exact valid FUSD/USDG and collateral amounts survive through wallet calldata.
- Excess precision, sub-minimum debt, over-balance collateral and over-capacity debt are blocked.
- Huge numeric strings are explicitly exercised in both fields and both tokens.
- Both old-first and new-first quote completion orders preserve current inputs and preview, without authorizing an unresolved new quote. The initial warm quote uses a different query key: reusing an unexpired cached quote for the same input is legitimate.
- Generated edit/clear/token-switch sequences cannot let pending Max overwrite a final manual loan edit.
- Separate fixed tests prove a token switch alone cancels pending Max, without another cancelling edit masking the result.
- No uncaught browser errors, unexpected external requests, or NaN/Infinity calculated output.

The first regression found that `parseUnits` silently rounded FUSD amounts beyond 18 decimal places. A second fixed case exposed Infinity in the preview when a huge FUSD amount reached the fixture quote calculation. The opening parser now rejects excess precision and values above `uint256` before they reach quoting; both regressions remain in the suite.

This first slice does not cover Next.js hydration/routing, actual wallet extensions, account-service or batch-manager paths, wallet switching/disconnection, real chain execution, receipt handling, every RPC failure mode, clipboard/IME semantics, or browsers other than Chromium. It does not replace contract or existing Node tests.
