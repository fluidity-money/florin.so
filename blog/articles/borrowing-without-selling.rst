Borrowing without selling: a guide to collateral in DeFi
================================================================

Selling is not the only way to access the value of an asset. In decentralized finance, some protocols let you deposit an asset as collateral and borrow another token against it. You keep exposure to the asset you deposited, but you also take on a debt that must eventually be repaid.

That distinction matters. Borrowing can change when you sell. It cannot make the cost of spending disappear.

Two sides of the same position
--------------------------------------

Think of a collateralized position as two balances. On one side is the collateral held by a smart contract. On the other is the outstanding debt, which may grow with interest or fees. Depending on the protocol, borrowed tokens may come from lenders or be minted against the collateral.

The collateral is not simply sitting in your wallet anymore. It is subject to the contract's withdrawal rules, pricing system, and liquidation conditions. You can usually withdraw only what the protocol considers surplus to the collateral needed to support your debt.

Keeping exposure also means keeping the downside. If your collateral loses value, the amount you owe does not automatically fall with it.

.. include:: /_includes/borrow-cta.rst

A borrowing limit is not a target
-----------------------------------------

Imagine Alice deposits 10 SPY tokens while SPY trades at $700, so her collateral is worth $7,000. Suppose the protocol requires collateral worth at least 110% of the debt. The interface shows she could borrow up to about $6,360. She borrows $3,000 instead, to leave room for price changes and accumulating interest.

Alice can be liquidated if her collateral falls below $3,300, which means SPY at $330. That is a 53% drop from where she started.

Bob makes the same deposit and borrows $5,000. His threshold is $5,500 of collateral, or SPY at $550. A 21% fall is enough.

Interest moves the threshold too. At 7% a year, Alice owes about $3,210 after twelve months, and her liquidation price has crept up to about $353 without her doing anything.

That extra room is a buffer, not a guarantee. A sharp market move can consume it quickly. A stablecoin can also lose its peg, and the protocol's price feed may behave differently from the price shown on an exchange.

A sensible question is not just "How much can I borrow?" It is "What would need to happen before this position becomes unsafe?"

What liquidation actually means
---------------------------------------

If a position no longer satisfies a protocol's collateral requirements, its collateral may be sold or transferred to repay debt. The borrower may also pay a penalty. Some systems liquidate part of a position; others close it entirely.

Liquidation is not a polite reminder to top up later. It is an onchain mechanism that can execute as soon as the relevant conditions are met. Price-feed updates, network congestion, and transaction ordering can all affect whether a repayment or collateral deposit arrives in time.

Before borrowing, understand these three things:

* Which price feed values the collateral, and when it updates.
* Which conditions trigger liquidation, including any system-wide rules.
* What happens to the collateral and any remaining debt after liquidation.

Your interest rate can matter more than its cost
------------------------------------------------

Some stablecoin protocols, including Florin and others based on Liquity's design, let borrowers choose their own interest rate. They keep the stablecoin near $1 through redemptions. When it trades below a dollar, anyone can hand in stablecoins and receive a dollar's worth of collateral for each one.

That collateral comes from borrowers, starting with those paying the lowest interest rate. If your position is redeemed, your debt and your collateral fall by the same dollar value. You do not lose money at that moment, but you lose part of the exposure you borrowed to keep. For someone who borrowed specifically to avoid selling, that is a partial sale they did not choose.

A low rate is cheaper while nothing happens. A rate near or above the market average makes you less likely to be first in line. Before choosing, check where your rate sits compared with other borrowers, and keep in mind that the average can move after you open.

Have an exit before you need one
----------------------------------------

Repaying typically means obtaining the token you owe and sending it to the protocol. That sounds straightforward until liquidity is thin, transaction fees rise, or the token trades above the price you expected.

Keep track of repayment costs, not just the advertised borrowing rate. Understand whether interest is variable, whether there are opening or closing fees, and whether any restrictions apply to changing your position. Review token approvals and contract addresses as carefully as the numbers on the screen.

Borrowing without selling can be useful. The useful part is flexibility, not free money. A good position is one you understand well enough to close, even when the market stops cooperating.
