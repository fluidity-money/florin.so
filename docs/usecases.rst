:last-updated: 2026-12-18
:seo-title: Florin use cases: Borrow, Leverage and Earn
:seo-description: Explore examples of borrowing FUSD against SPY, increasing Stock Token exposure with Leverage, and earning through the Stability Pool, with risks.

Florin use cases
================

Florin lets you do more with your Stock Tokens than hold them. Here are a few ways people
use it. The numbers are examples only, with SPY at $705, and leave out fees.

Get dollars without selling
---------------------------

Alice holds 10 SPY, worth $7050. She needs $2000 for a new laptop, but she doesn't want
to sell, because she believes the S&P 500 will keep going up.

She deposits her 10 SPY into Florin and borrows 2000 FUSD at an interest rate she sets
herself. If she'd rather have USDG, she can pick it when she opens the position, and
Florin swaps the FUSD to USDG for her in the same transaction.

* She picks a rate around the middle of what other borrowers pay. A lower rate costs
  less, but redemptions reach the lowest rates first and repay part of her debt with her SPY.
  A higher rate costs more but keeps her further back in line.
* Her collateral ratio is $7050 / $2000, which is 3.53. That's far above the minimum of
  1.10, so SPY would have to fall by almost 70% before she could be liquidated.
* She still owns all 10 SPY, so if SPY goes up, she keeps the gains.
* When she's ready, she repays 2000 FUSD plus interest and gets her 10 SPY back.

Increase your exposure with Leverage
------------------------------------

Bob holds 10 SPY and wants more exposure to the S&P 500 without adding more money.

He uses Leverage to take his position to 2x in one click. Florin borrows FUSD against his
SPY, swaps it for more SPY and adds it to his collateral.

* He now has about 20 SPY of exposure, worth $14,100, against about $7050 of debt.
* If SPY goes up 10%, his position gains about 20%.
* The same works the other way. If SPY goes down 10%, he loses about 20%, and he can be
  liquidated if SPY falls by around 45%.

Leverage goes up to 6x. The higher he goes, the closer his liquidation price gets to the
current price.

Earn with your FUSD
-------------------

Carol holds 5000 FUSD and wants it to earn something.

She deposits it into the Stability Pool. In return, she earns a share of 75% of the
interest all borrowers pay, plus SPY from liquidations.

* When a borrower is liquidated, the Stability Pool repays their debt with FUSD from the
  pool, and depositors receive the borrower's SPY, worth up to 105% of the debt.
* She can withdraw her FUSD and her SPY gains at any time, including while the stock
  market is closed.
* Liquidation gains aren't guaranteed. If SPY drops sharply, for example when the market
  reopens after a weekend, the SPY she receives can be worth less than the FUSD used.

----

Every strategy above carries risk, including liquidation if you borrow. Read the
:doc:`risk-disclosure` before you start.
