:last-updated: 2026-12-18
:seo-title: Florin 101: Stock Token borrowing and FUSD
:seo-description: Learn how Florin uses SPY Stock Token collateral on Robinhood Chain to back FUSD loans, with an introduction to collateral ratios and liquidations.

Florin 101
==========

Florin is a protocol deployed to Robinhood Chain that lets you borrow Florin USD against
the Robinhood SPY Stock Token.

What's Robinhood Chain?
-----------------------

Robinhood Chain is an Arbitrum-based blockchain. Arbitrum is the leading blockchain
technology for financial application smart contracts, and Robinhood Chain is one of the
chains built with it.

Robinhood Chain is run by Robinhood the company, and it has stocks converted to Stock
Tokens, a superset of the ERC20 token with features supporting rebasing for stock
splitting and dividend payments.

Florin is a set of smart contracts deployed to Robinhood Chain. A website has been built
that lets you connect to the smart contracts, and the website runs at https://florin.so.

What are Florin US Dollars (FUSD)?
----------------------------------

Florin US Dollars (FUSD) are stablecoins pegged to the US dollar, borrowed against the SPY
token, a tokenised S&P 500 share token. FUSD is overcollateralised. Every FUSD is backed by
a loan secured by more than $1 of SPY.

Liquidations keep FUSD backed. Borrowers whose collateral ratio falls below the minimum of
1.10 (110%) are liquidated. Redemptions keep FUSD at $1. Anyone can redeem 1 FUSD for $1
worth of SPY, minus a small fee, taken from the loans with the lowest interest rates first.

For example:
^^^^^^^^^^^^

Alice deposits *3 SPY* to borrow *$1500*. Each SPY is worth *$705*, so her collateral is
worth *$2115*.

She receives *1500 FUSD* and owes *1500 FUSD* to the protocol. She sets her interest rate at
*2.25%* a year, which is added to her debt over time.

Her collateral ratio is *$2115 / $1500*, which is *1.41*.

.. list-table::
	:widths: 65 35

	* - Amount borrowed
	  - $1500
	* - Amount of SPY collateral
	  - 3 SPY
	* - SPY collateral value
	  - $2115
	* - Collateral ratio
	  - 1.41

.. mermaid::

   flowchart LR
     Alice -->|"Deposits 3 SPY worth $2115"| Florin
     Florin -->|"Lends 1500 FUSD"| Alice

Alice can go and do whatever she wants with the FUSD, but she must keep her collateral
ratio above the minimum of 1.10 (110%). If she doesn't, then Florin will liquidate her,
taking the collateral she put up to borrow FUSD, and burning FUSD equal to her debt. The
FUSD that's burned comes from Stability Pool depositors like Bob, who have chosen to
supply FUSD in exchange for a share of the liquidated collateral.
