Borrowing without selling: a guide to collateral in DeFi
================================================================

You can get cash out of an asset without selling it. In DeFi, some protocols let you deposit an asset as collateral and borrow a stablecoin against it. You keep the exposure, and you take on a debt you will eventually repay.

Borrowing lets you choose when to sell. You still pay for what you spend, through interest and through risk.

Two sides of the same position
--------------------------------------

A collateralized position has two balances. On one side is your collateral, held by a smart contract. On the other is your debt, which grows with interest. Depending on the protocol, the borrowed tokens come from lenders or are minted against your collateral.

While the loan is open, the contract holds your collateral. You can withdraw only the part it does not need to back your debt.

Keeping the exposure means keeping the downside. If your collateral falls in value, your debt stays the same.

.. include:: /_includes/borrow-cta.rst

Borrow well below the limit
-----------------------------------------

Imagine Alice deposits 10 SPY tokens while SPY trades at $700, so her collateral is worth $7,000. The protocol requires collateral worth at least 110% of the debt, so she could borrow up to about $6,360. She borrows $3,000 instead.

Alice can be liquidated if her collateral falls below $3,300, which means SPY at $330. That is a 53% drop from where she started.

Bob makes the same deposit and borrows $5,000. His threshold is $5,500 of collateral, or SPY at $550. A 21% fall is enough.

Interest moves the threshold too. At 7% a year, Alice owes about $3,210 after twelve months, and her liquidation price has crept up to about $353 without her doing anything.

The gap between the loan and the limit is the buffer. A sharp drop can use it up in hours, and the protocol's price feed can lag or differ from what an exchange shows. The number to watch is your liquidation price, and how far the market is from it.

What liquidation means
---------------------------------------

If your collateral falls below the required ratio, the protocol closes your position. You keep what you borrowed, but you lose collateral worth more than the debt.

It happens automatically, as soon as the condition is met. A top-up sent a few minutes late, or stuck behind network congestion, arrives too late. Before you borrow, find out which price feed values your collateral and how often it updates.

Your interest rate can matter more than its cost
------------------------------------------------

Florin and other protocols based on Liquity's design let you choose your own interest rate. They keep the stablecoin near $1 through redemptions. When it trades below a dollar, anyone can hand in stablecoins and receive a dollar's worth of collateral for each one.

That collateral comes from borrowers, starting with the lowest interest rates. If your position is redeemed, your debt and your collateral fall by the same dollar value. You lose no money, but you lose some of the exposure you borrowed to keep. For someone who borrowed to avoid selling, that is a partial sale they did not choose.

A low rate is cheaper while nothing happens. A rate near or above the average puts you further back in line. Check where yours sits before you open, and again later, because the average moves.

Plan how you will repay
----------------------------------------

To close, you need the token you owe. If you spent it, you will have to buy it back, possibly when it trades slightly above $1 or when fees are high. Know where you would get it before you need it.

On Florin, the borrow screen shows your liquidation price and where your rate sits against other borrowers before you open a position.
