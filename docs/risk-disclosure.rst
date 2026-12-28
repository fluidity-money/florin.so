:last-updated: 2026-12-28
:seo-title: Florin risks: collateral, FUSD and smart contracts
:seo-description: Review Florin risks covering Stock Token collateral, liquidations, FUSD depegs, oracles, market closures, governance, and smart contract security.

Risk disclosure
===============

Dependencies
------------

* Oracles: Chainlink for collateral pricing, and Chainlink's Robinhood Chain sequencer
  uptime feed
* Collateral assets: the SPY Stock Token on Robinhood Chain, backing FUSD
* Stock Token issuer: Robinhood, which can pause the SPY Stock Token

Chain Risk
----------

* Deployment chain: Robinhood Chain
* Cross-chain: none
* Bridging: none

Smart Contract Risks
--------------------

Florin has no manual pause or freeze function. It does pause some operations
automatically outside US stock market hours, on market holidays, and whenever the SPY
Stock Token itself is paused, for example during corporate actions like stock splits and
dividend payments. The protocol can also shut down a borrow market automatically after an
extreme price drop of its collateral or an oracle failure. Governance can shut down a
borrow market manually through the 7-day timelock.

* Audits: an audit is in progress, and the report will be published here once it's complete
* Pause function: automatic only, during market closures and Stock Token pauses. Florin is
  open 24/5, from Sunday 20:00 to Friday 20:00 US Eastern time, outside market holidays.
  See :doc:`how-does-florin-differ-from-liquity` for what's enabled during a pause
* Protocol freeze function: none
* Protocol shutdown function: yes, per borrow market, triggered automatically or by
  governance through the timelock
* FUSD whitelist or blacklist: none
* FUSD transfer freeze functionality: none

Collateral Risk
---------------

* Collateral assets accepted: the SPY Stock Token only, with more Stock Tokens planned
* Governance can add new collateral assets as separate borrow markets. An existing borrow
  market's collateral can't be swapped or removed.
* Stock Tokens are issued by Robinhood. If Robinhood pauses the SPY Stock Token, Florin
  pauses the SPY market with it, and the token can't be moved until the issuer unpauses it.
* The bytecode of the Stock Token exposes an ``adminBurn(address,uint256)`` function and
  consults an access registry on transfers. The issuer can therefore burn collateral held
  by Florin's pools or block their addresses, which would freeze the branch.

**What's the shared-collateral risks?**

SPY is the only collateral today, so this applies once more Stock Tokens are added. Each
collateral asset is its own borrow market, with its own group of borrowers and its own
Stability Pool backing their debts. This affects user groups differently:

* Borrowers: Collateral risk is limited to the collateral asset held by the borrower. A
  borrower isn't directly affected by a failure of another collateral asset.
* FUSD Holders: FUSD relies on effective liquidations in every borrow market to stay
  overcollateralised. Holders are exposed to the risks of all supported collateral assets.
* Earners: Stability Pool depositors only get exposure to the collateral of the pool they
  choose. However, as FUSD holders, they are affected by a potential depeg in the same way.

**Are there any safety mechanisms in place for potential de-pegs of the underlying collateral asset?**

The protocol protects each borrow market from becoming undercollateralised by limiting
debt creation and collateral withdrawal in unhealthy markets, and by shutting down the
market as a last resort. There are two safety thresholds:

* Critical Threshold (CT): If the total collateral ratio (TCR) of a borrow market falls
  below the CT of 130%, new debt creation is blocked. Collateral can only be withdrawn
  together with a debt repayment of at least the same value.
* Shutdown Threshold (ST): If the TCR drops below the ST of 110%, the protocol shuts down
  the borrow market and disables all borrowing operations except closing Troves. Users
  can then redeem FUSD against the market's collateral at a better rate than the oracle
  price.

Oracle Risk
-----------

If the Chainlink oracle fails, the collateral could be priced inaccurately, leading to
unfavourable redemptions or to excessive or delayed liquidations.

While the market is paused, Florin keeps using the last price from before the pause.
Liquidations still run during a pause, so they use that price, which may be hours or days
old. When the market reopens, the SPY price can gap up or down, and Troves can move below
the minimum collateral ratio all at once.

**Mitigation:**

* The system shuts down the borrow market if Chainlink's sequencer uptime feed reports a
  Robinhood Chain sequencer outage for longer than 24 hours.
* Governance can shut down the borrow market manually through the timelock if the oracle
  stops reporting correctly.
* Upon shutdown, redemptions use the last recorded price, limiting the time window for
  exploiters to take advantage of a stale oracle.

Market Pause Risk
-----------------

Weekends and market holidays add up to about 31% of the year, and the longest scheduled
pause in 2026 lasted 79 hours. This has a few side effects:

* **FUSD peg:** Redemptions are disabled during a pause, so nobody can redeem FUSD for $1
  worth of SPY. If FUSD trades below $1, it may stay there until the market reopens.
* **Interest rate changes:** Borrowers can change their interest rate for free once 7 days
  have passed since their last change. Florin reopens at the same time every week, so a
  borrower can make a free change just before each Sunday reopening, already knowing what
  happened over the weekend. This can push redemptions onto other borrowers.
* **Pauses below the Critical Threshold:** If a borrow market's TCR is below 130% when a
  pause starts, borrowers may be unable to close their Trove, join a batch or change their
  interest rate again within 7 days. The price doesn't update during a pause, so this lasts
  until the market reopens, unless borrowers repay debt or add enough collateral to bring
  the TCR back above 130%. Repaying and adding collateral stay enabled.

Infrastructure Risk
-------------------

* Onchain infrastructure: the Robinhood Chain sequencer. If it goes down, transactions
  could be delayed or dropped.
* Liquidations need a bot to call them. Florin runs a liquidation bot, and anyone can run
  their own, since liquidations are permissionless.
* Off-chain infrastructure, including the website at https://florin.so and the indexer
  behind it, is open source, publicly accessible, and run by Fluidity Labs.

Governance and Economic Risk
----------------------------

* Core protocol: immutable. Existing contracts can't be changed.
* Upgradable code: only the governance contract itself
* Upgradable parameters: market hours, the holiday calendar, and new collateral assets
* Timelocks: every governance action is queued by the Florin multisig and can only run
  after a 7-day timelock
* There's no governance token at launch.
* 25% of borrower interest goes to the governance contract.

**Bad Debt mitigation and Branch Shutdown:**

In extreme cases, such as a severe drop in collateral value or a failure of the
collateral, a borrow market may become undercollateralised. For Stock Tokens, the main
case is a large price gap when the market reopens after a weekend or holiday. This could
lead to a shutdown of the borrow market, and the remaining debt could become bad debt,
meaning it's no longer backed by enough collateral. In the worst case, this could lead to
a bank run, where part of the system debt can't be cleared and part of the FUSD supply
can never be redeemed.

**Mitigation:**

Florin has built-in thresholds. When a borrow market's TCR falls below the Critical
Threshold of 130%, debt creation is paused and collateral withdrawals are restricted. If
the TCR drops further below the Shutdown Threshold of 110%, the protocol shuts down the
market, stops new borrowing, and allows urgent redemptions. These redemptions are
designed to clear as much debt as possible by letting users redeem FUSD at favourable
rates.

Once more Stock Tokens are added, redemptions are split in proportion to the "outside"
debt of each borrow market, meaning the total debt borrowed against a collateral minus
the size of that market's Stability Pool. That way, redemptions mainly reduce the debt of
the market with the least Stability Pool backing, lowering the risk that it ever drops
below the thresholds.

If the collateral price crash is severe, part of the FUSD supply may become unbacked. If
the unbacked portion is small, FUSD can keep its peg as long as there's no major loss of
confidence. If confidence erodes, FUSD may depeg, leading to mass redemptions. In the
worst case, all backed FUSD could be redeemed, leaving only the unbacked portion,
potentially reducing FUSD's value to zero. The outcome ultimately depends on the market's
confidence in FUSD and the system's ability to contain further risks.

Liquidity Risk
--------------

Florin operates a single borrow market, backed by the SPY Stock Token. It has its own
Stability Pool, user-set interest rates, and a minimum collateral ratio of 110%.

Borrower interest is split two ways:

1. Stability Pool (75%): 75% of the interest paid by borrowers goes to FUSD depositors in
   the Stability Pool, along with liquidation gains in SPY. The Stability Pool absorbs
   liquidations, which keeps the borrow market solvent.

   Potential risk:

   There's no guarantee that liquidation gains are actually gains. In the worst case, for
   example when SPY gaps down at market open or the oracle lags behind, the gains could
   turn into losses.

2. Governance (25%): The remaining 25% goes to the governance contract, controlled by the
   Florin multisig through the 7-day timelock.

**Redemption mechanism and risk for FUSD Stability**

To keep FUSD from falling below $1, any FUSD holder can redeem 1 FUSD for $1 worth of
SPY, minus a redemption fee. Redemptions start with the Troves that have the lowest
interest rates. A redeemed borrower's debt goes down by the same value as the SPY taken,
so they don't make a net loss in dollar terms. They do lose that part of their SPY
exposure. Collateral redemptions are disabled while the market is paused, and urgent
redemptions stay enabled.

**Liquidation Process**

When a Trove is liquidated, the system first uses the Stability Pool. If the pool has
enough FUSD, it burns FUSD equal to the borrower's debt and gives the pool's depositors
the borrower's SPY, worth up to 105% of the debt. Any collateral left over can be claimed
back by the borrower.

If the Stability Pool can't cover the whole debt, there are two fallbacks:

* Just-in-Time (JIT) Liquidation: A liquidator deposits the FUSD needed to cover the
  remaining debt into the Stability Pool, then liquidates, receiving SPY worth 105% of
  the debt in return.
* Redistribution Mode: If nobody does a JIT liquidation, the remaining debt and SPY worth
  up to 110% of it are redistributed to the other SPY borrowers. Their debt goes up, and
  they receive a matching share of the liquidated collateral.

MEV Risks
---------

**Frontrunning risk**

Borrowers may try to avoid redemptions by raising their Trove's interest rate, or by
closing and reopening their Trove, when they see FUSD trading below $1. Because
redemptions target the lowest interest rates first, this lets them push redemptions onto
other borrowers.

**Mitigation:**

Two fees make this costly:

1. Upfront Borrowing Fee: Charged when a borrower opens a Trove or increases its debt,
   equal to 7 days of the average interest rate in the borrow market. This makes it
   expensive to keep closing and reopening Troves to avoid redemptions.
2. Premature Adjustment Fee: Charged when a borrower changes their interest rate within 7
   days of their last change. This stops borrowers from quickly changing their rate to
   avoid being redeemed against.

These fees make it hard for borrowers to frontrun redemptions.

**Flash Loans risk**

With SPY as the only collateral, this doesn't apply yet. Once more Stock Tokens are
added, redemptions are routed to each borrow market in proportion to its outside debt.
An attacker could use a flash loan to deposit FUSD into the Stability Pools of markets
they want to avoid, steering redemptions toward the collateral they prefer.

This could increase the attacker's profit, but it doesn't take value from the protocol or
hurt the system's health. Flash loan fees and competition between redeemers limit the
benefit.

Mitigation: No fix is required. The cost of flash loans and the small effect on the
protocol contain the risk.

NFT loan transfer risk
----------------------

Troves are represented as NFTs, so positions can be transferred between accounts, for
example from a hot wallet to a cold wallet. Trading them on a marketplace carries extra
risks. For example, Trove delegations and management accounts aren't cleared after a
transfer, and the owner can reduce the Trove's collateral right before a sale.
