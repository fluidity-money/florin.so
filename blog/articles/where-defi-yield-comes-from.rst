Where does DeFi yield actually come from?
=================================================

Say you have $10,000 and two places to put it.

The first is a trading pool. We will call it Meadow. It advertises 18% a year.

The second is a stability pool, the kind Florin has. It advertises 6% a year.

18% looks like the obvious choice. But the number alone tells you very little. What matters is who is paying you, and why. In DeFi, the money usually comes from one of four places.

Interest: someone wants to borrow
-----------------------------------------

You lend your money to people who want to borrow it. They pay interest, and you receive it.

The catch is getting your money back. If most of it is lent out at the moment you want to withdraw, you have to wait until borrowers repay.

Fees: someone wants to trade
------------------------------------

You put two tokens into a pool, for example ETH and a dollar stablecoin. Traders use the pool to swap one for the other, and pay a small fee each time. You get a share of those fees.

The catch is that the pool keeps rebalancing as prices move. You end up holding more of whichever token went down. You can earn fees and still end up with less than if you had just held the two tokens.

Incentives: someone wants you to stay
---------------------------------------------

A protocol pays you in its own token to get you to deposit. Nobody earned this money. It is a marketing cost.

This is where most of Meadow's 18% comes from. Only 5% is trading fees. The other 13% is reward tokens.

The catch is that rewards end. When they do, Meadow pays 5%. And if the reward token halves in price before then, that 13% was really worth 6.5%.

Liquidations: someone's loan went bad
-------------------------------------------------

When people borrow against an asset, that asset has to stay worth more than the loan. If its price falls too far, the loan is closed. This is called a liquidation, and someone has to pay off the loan when it happens.

On Florin, that is the Stability Pool. You deposit FUSD, Florin's dollar stablecoin. When a loan is liquidated, the pool's FUSD pays off the debt, and depositors get the borrower's SPY instead. The SPY is worth a bit more than the debt, so depositors come out ahead.

Say Carol has $10,000 of FUSD in a pool of $1,000,000, so she owns 1% of it. A loan with $50,000 of debt and $53,000 of SPY gets liquidated. Carol's FUSD goes down by $500, and she receives $530 of SPY. She made $30.

The pool also receives part of the interest that borrowers pay. That interest is where the 6% comes from. Liquidation gains come on top.

The catch is timing. Liquidations happen when SPY is falling. If SPY drops another 5% before Carol sells, her $530 is worth about $504, and most of her gain is gone.

.. include:: /_includes/earn-cta.rst

So, Meadow or the stability pool?
-------------------------------------

Meadow's 18% is mostly rewards, and drops to 5% when they end. The stability pool's 6% is paid by borrowers, so it lasts as long as people borrow. It can still go up or down, but nobody is paying it out of a marketing budget.

Any of these can also lose money if the code has a bug. Before you deposit anywhere, ask three questions. Who is paying me? In which token? And what could stop me from getting my money out?
