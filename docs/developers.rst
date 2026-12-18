:last-updated: 2026-12-18
:seo-title: Florin GraphQL API: queries and integration
:seo-description: Query Florin borrowing totals, wallet positions, Stability Pool rewards, and APR history with GraphQL examples and details on response caching.

Developers
==========

Extra smart contract functions
-------------------------------


Using the graph
---------------

Florin provides a graph endpoint that can be queried at
https://graph.superposition.so/robinhood-testnet/florin.

All requests include the ingestor block height as an extension.

Reading borrowing totals
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

.. raw:: html

	<div class="graph-example" data-graph-example>
		<div class="graph-example__explanation">
			<p><code>borrowDetails</code> returns borrowing totals by collateral, with no arguments.</p><ul><li><code>collateral.name</code>: collateral name.</li><li><code>avgRatePa</code>: average annual borrowing rate.</li><li><code>deposited</code>: deposited collateral amount.</li><li><code>debtIssued</code>: issued debt amount.</li></ul><p>Amounts are raw 18-decimal integer strings. Percentages are display-ready strings; preserve these strings rather than converting raw amounts to JavaScript floating-point numbers.</p>
		</div>
		<div class="graph-example__console">
			<div class="graph-example__label" id="borrow-details-query">curl request</div>
			<pre tabindex="0" aria-labelledby="borrow-details-query"><code>curl https://graph.superposition.so/robinhood-testnet/florin \
	  -H 'Content-Type: application/json' \
	  -d '<span data-graph-body>{"query":"query BorrowDetails { borrowDetails { collateral { name } avgRatePa deposited debtIssued } }"}</span>'</code></pre>
			<button type="button" data-graph-run>Send</button>
			<p data-graph-status role="status" aria-live="polite">Click Send to send a request to the testnet graph.</p>
			<pre class="graph-example__response" tabindex="0" aria-label="GraphQL response"><code data-graph-response>No request sent yet.</code></pre>
		</div>
	</div>

Reading stability pool rewards
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

.. raw:: html

	<div class="graph-example" data-graph-example>
		<div class="graph-example__explanation">
			<p><code>earnRewards</code> returns stability pool reward metrics by collateral, with no arguments.</p><ul><li><code>collateral.name</code>: collateral name.</li><li><code>apr7dAvg</code>: average APR over the last seven days.</li><li><code>apr24hAvg</code>: average APR over the last 24 hours.</li><li><code>poolSize</code>: pool amount as a raw 18-decimal integer string.</li><li><code>coverage</code>: coverage percentage.</li></ul><p>APR and coverage values are display-ready percentage strings. Historical APR is not a promise of future returns.</p>
		</div>
		<div class="graph-example__console">
			<div class="graph-example__label" id="earn-rewards-query">curl request</div>
			<pre tabindex="0" aria-labelledby="earn-rewards-query"><code>curl https://graph.superposition.so/robinhood-testnet/florin \
	  -H 'Content-Type: application/json' \
	  -d '<span data-graph-body>{"query":"query EarnRewards { earnRewards { collateral { name } apr7dAvg apr24hAvg poolSize coverage } }"}</span>'</code></pre>
			<button type="button" data-graph-run>Send</button>
			<p data-graph-status role="status" aria-live="polite">Click Send to send a request to the testnet graph.</p>
			<pre class="graph-example__response" tabindex="0" aria-label="GraphQL response"><code data-graph-response>No request sent yet.</code></pre>
		</div>
	</div>

Finding open positions for a wallet
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

.. raw:: html

	<div class="graph-example" data-graph-example>
		<div class="graph-example__explanation">
			<p><code>openPositions(owner: Address!)</code> returns the indexed open positions owned by a wallet.</p><p>Copy the curl command and replace the zero-address placeholder with the wallet address you want to inspect. The Send button uses the placeholder address. An empty list means no open positions were returned for that address.</p><ul><li><code>troveId</code> and <code>troveManager</code>: together identify the position.</li><li><code>owner</code>: position owner.</li><li><code>debt</code>, <code>collateral</code>, and <code>stake</code>: raw 18-decimal integer strings.</li><li><code>annualInterestRate</code>: display-ready annual interest percentage.</li><li><code>interestBatchManager</code>: nullable batch-manager address.</li></ul><p>Keep the trove ID as a string to avoid integer precision loss. Newly opened or changed positions may not appear until indexed.</p>
		</div>
		<div class="graph-example__console">
			<div class="graph-example__label" id="open-positions-query">curl request</div>
			<pre tabindex="0" aria-labelledby="open-positions-query"><code>curl https://graph.superposition.so/robinhood-testnet/florin \
	  -H 'Content-Type: application/json' \
	  -d '<span data-graph-body>{"query":"query OpenPositions { openPositions(owner: \"0x0000000000000000000000000000000000000000\") { troveId troveManager owner debt collateral stake annualInterestRate interestBatchManager } }"}</span>'</code></pre>
			<button type="button" data-graph-run>Send</button>
			<p data-graph-status role="status" aria-live="polite">Click Send to send a request to the testnet graph.</p>
			<pre class="graph-example__response" tabindex="0" aria-label="GraphQL response"><code data-graph-response>No request sent yet.</code></pre>
		</div>
	</div>

Reading stability pool APR history
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

.. raw:: html

	<div class="graph-example" data-graph-example>
		<div class="graph-example__explanation">
			<p><code>stabilityPoolApr</code> returns the SPY stability pool APR history for the last 30 days, with no arguments.</p><p>The result is a list of display-ready percentage strings, not objects, so this field has no nested selection set. The response does not include timestamps; do not infer date labels from the values alone.</p><p>Historical APR is not a guaranteed future yield.</p>
		</div>
		<div class="graph-example__console">
			<div class="graph-example__label" id="stability-pool-apr-query">curl request</div>
			<pre tabindex="0" aria-labelledby="stability-pool-apr-query"><code>curl https://graph.superposition.so/robinhood-testnet/florin \
	  -H 'Content-Type: application/json' \
	  -d '<span data-graph-body>{"query":"query StabilityPoolApr { stabilityPoolApr }"}</span>'</code></pre>
			<button type="button" data-graph-run>Send</button>
			<p data-graph-status role="status" aria-live="polite">Click Send to send a request to the testnet graph.</p>
			<pre class="graph-example__response" tabindex="0" aria-label="GraphQL response"><code data-graph-response>No request sent yet.</code></pre>
		</div>
	</div>

.. _market-hours-query:

Reading market hours
~~~~~~~~~~~~~~~~~~~~

.. raw:: html

	<div class="graph-example" data-graph-example>
		<div class="graph-example__explanation">
			<p><code>marketHours(priceFeed: Address!): MarketHours!</code> returns the latest indexed weekly schedule and holiday overrides for a price-feed contract. This example uses the deployed SPY price feed, not the collateral token address.</p>
			<p>Edit the JSON request on the right to query another price feed, then select Send. Values are exact unsigned decimal strings: decode them with JavaScript <code>BigInt</code>, never <code>Number</code>.</p>
			<ul><li><code>stockMarketWord</code>: nullable packed weekly opening hours. Null means no weekly update has been indexed; the string <code>"0"</code> instead means closed all week.</li><li><code>holidayWords</code>: latest indexed value per holiday key, sorted by key. Each item contains <code>key</code> and <code>newValue</code>. Zero-valued updates are retained and clear that holiday closure.</li></ul>
			<p>This is a current indexed snapshot, not historical availability or a live paused-status check. Same-block updates use ingestion order. Check <code>extensions.florinIndexedBlock</code> for indexing progress.</p>
		</div>
		<div class="graph-example__console">
			<div class="graph-example__label" id="market-hours-request">curl request — editable JSON body</div>
			<pre tabindex="0" aria-labelledby="market-hours-request"><code>curl https://graph.superposition.so/robinhood-testnet/florin \
	  -H 'Content-Type: application/json' \
	  -d '<span data-graph-body contenteditable="true" role="textbox" aria-label="Market hours JSON request" aria-multiline="true" spellcheck="false">{"query":"query MarketHours($priceFeed: Address!) { marketHours(priceFeed: $priceFeed) { stockMarketWord holidayWords { key newValue } } }","variables":{"priceFeed":"0xb7dc3a2596e9a0571b6e104d2f1a3d35b0653862"}}</span>'</code></pre>
			<button type="button" data-graph-run>Send</button>
			<p data-graph-status role="status" aria-live="polite">Click Send to query the indexed market schedule.</p>
			<pre class="graph-example__response" tabindex="0" aria-label="GraphQL response"><code data-graph-response>No request sent yet.</code></pre>
		</div>
	</div>

Decoding the schedule
^^^^^^^^^^^^^^^^^^^^^

The weekly word contains seven 12-bit **open** windows, Sunday first. For day
index ``d`` (Sunday = 0, Saturday = 6), decode:

.. code-block:: javascript

	const word = BigInt(stockMarketWord);
	const slot = (word >> BigInt(12 * d)) & 4095n;
	const start = Number(slot & 63n);
	const duration = Number((slot >> 6n) & 63n);
	const disableDST = (word & (1n << 84n)) !== 0n;

``start`` and ``duration`` are half-hour units from exchange-local midnight.
A day is open when ``duration != 0`` and ``start <= halfHour < start + duration``.
Zero duration means closed all day. Conversion to ``Number`` is safe only after
masking these small fields. Windows do not wrap into the next day.

Bit 84 disables daylight saving: when set, use fixed UTC−05:00 year-round.
Otherwise use US Eastern Time: DST begins on the second Sunday in March at
07:00 UTC and ends on the first Sunday in November at 06:00 UTC. Derive weekday,
date and half-hour from exchange time, not the viewer's timezone.

Each holiday key is ``(month << 5) | day`` (month 1–12, day 1–31), with **no year**.
Decode ``newValue`` using the same low-six-bit start and next-six-bit duration,
but this interval is **closed**, not open. A holiday only removes time from the
weekly open window. Missing keys or zero duration add no closure; ``"3072"``
closes the whole day (48 half-hours). Endpoints are exclusive, and 48 denotes the
following midnight. Bits above the defined fields are ignored by the contract.

A calendar should merge consecutive closed half-hours into events, including
partial-day pauses. The :doc:`market-hours-interactive-calendar` implements this.
Holiday keys repeat by month/day until updated or cleared, so applying the current
snapshot to another year does not establish that year's official holiday schedule.
The query does not include holiday names or validity years. Even during a scheduled
open window, the stock token can be paused separately; use the price feed's onchain
``isStockPaused()`` when checking current pause status.

If the weekly word is null, show an unavailable state rather than treating it as
zero. For HTTP failures, GraphQL errors, or malformed responses, retain an explicit
error state and allow retry; do not fall back to fabricated events or imply that
blank dates mean trading is available.

Named query caching
~~~~~~~~~~~~~~~~~~~

The Bunny GraphQL middleware caches eligible public queries by their
case-sensitive operation name, such as ``BorrowDetails``, not their root field
name, such as ``borrowDetails``. The current policy in
``bunny-cdn-middleware/main.ts`` is:

.. list-table:: Florin cache policies (seconds)
	:header-rows: 1

	* - Operation name
	  - Fresh TTL
	  - Additional stale-while-revalidate window
	* - ``BorrowDetails``
	  - 3600
	  - 60
	* - ``EarnRewards``
	  - 3600
	  - 60
	* - ``OpenPositions``
	  - 10
	  - 10
	* - ``Markets``
	  - 60
	  - 30
	* - ``StabilityPoolApr``
	  - Not cached (not allowlisted)
	  - None

Within the fresh TTL, a cached response is returned without an origin request.
During the additional stale window, the middleware can return the old response
immediately and refresh it in the background. After both windows expire, the
request waits for an origin response. These windows describe cache freshness,
not how recently the indexer processed the chain; check the response's ingestor
block height before treating a confirmed transaction as indexed.

The curl examples below each contain a single named operation, so the middleware
can infer its name without a separate JSON ``operationName`` property. For a
document containing multiple operations, supply ``operationName`` to select one.
Anonymous queries, unlisted names, mutations, subscriptions, batched requests and
persisted-query extensions bypass this cache.

The operation name selects the policy, but is not the whole cache key. The key
also includes the complete query payload (including variables and any
``operationName``), HTTP method, endpoint path, and the ``Accept``,
``Accept-Language`` and ``Origin`` headers, along with the middleware's origin
configuration and policy. Different wallet addresses or field selections do not
share a cached response. Query text formatting can also produce a different
cache entry.

Requests carrying ``Authorization``, ``Cookie`` or ``X-API-Key`` bypass shared
caching. To explicitly bypass it, add ``-H 'Cache-Control: no-cache'`` to a curl
command. Request ``no-store``, ``max-age=0`` and ``Pragma`` also bypass it; browser
fetch options or DevTools' Disable cache setting can therefore prevent cache
hits. Only eligible successful JSON responses are stored: GraphQL errors,
non-200 responses, cookies and origin cache restrictions can prevent storage.

To inspect caching, add ``-i`` to a curl command and read these response headers:

* ``X-GraphQL-Cache``: ``HIT`` for a fresh cached response, ``STALE`` for a cached
  response served during background refresh, ``MISS`` for an eligible origin
  response, ``BYPASS`` when caching is skipped, or ``ERROR`` on a middleware error.
  A ``MISS`` does not guarantee that the cache write succeeded.
* ``X-GraphQL-Cache-TTL``: the configured fresh TTL in seconds, excluding the
  stale window, on ``MISS``, ``HIT`` and ``STALE`` responses.
* ``Age``: elapsed seconds since the origin fetch began for that response.
  Subtract it from the TTL, with a minimum of zero, to estimate remaining
  freshness. A ``STALE`` response has no fresh time remaining.

The POST examples deliberately return ``Cache-Control: private, no-store`` to
prevent ordinary browser or downstream caches from reusing responses without
accounting for the POST body. This does not disable the middleware's own
body-aware cache. The Send buttons use the same payloads and caching rules as
the displayed commands.