Where does DeFi yield actually come from?
=================================================

Two DeFi products can show the same yield and carry very different risks. One collects interest from borrowers. Another earns trading fees. A third pays you in a token that is falling faster than it arrives.

So before comparing numbers, ask who is paying, and what they are paying for.

Interest: someone wants to borrow
-----------------------------------------

In a lending market, borrowers pay to use capital that lenders supply. The rate rises and falls with demand, and the protocol usually keeps a cut.

A high rate can mean strong demand. It can also mean liquidity is scarce. Money that is lent out is not sitting in the pool, so if most of it is borrowed, you may have to wait to withdraw.

Fees: someone wants to trade
------------------------------------

Liquidity providers deposit pairs of assets so traders can swap between them, and they earn a share of the fees. More volume means more fees, but fees are only half the result.

As prices move, the pool rebalances. You end up holding more of whatever fell and less of whatever rose, so the position can trail simply holding both assets, even after fees. With concentrated liquidity, a position that drifts out of its price range stops earning until you move it, and moving it costs transactions.

Incentives: someone wants you to stay
---------------------------------------------

Protocols often pay reward tokens to attract deposits. That money comes from the protocol's budget, not from borrowers or traders.

Say a pool called Meadow shows 18% a year. 5% comes from trading fees and 13% from a reward token. When the campaign ends, the pool pays 5%. If the reward token halves in price before then, the 13% was really 6.5%. The 5% is the part the pool earns on its own.

Liquidations: someone's loan fell below its limit
-------------------------------------------------

Lending protocols need someone to absorb loans whose collateral is no longer enough. In some designs, that is a stability pool. Depositors put stablecoins in the pool. When a loan is liquidated, those stablecoins cancel its debt, and depositors receive its collateral, which is worth more than the debt it covered. Some pools also receive a share of the interest borrowers pay.

Say Carol has $10,000 in a pool of $1,000,000, a 1% share. A loan with $50,000 of debt and $53,000 of collateral is liquidated. The pool cancels the debt, so Carol's deposit falls by $500, and she receives $530 of collateral. That is a $30 gain.

It arrives when markets are falling, and it arrives in the collateral rather than in dollars. If that collateral drops another 5% before she sells, her $530 becomes about $504, and most of the gain is gone. Returns like this come in bursts, so last month's yield says little about next month's. When you compare pools, check how much of the return comes from interest and how much from liquidations.

.. include:: /_includes/earn-cta.rst

What the number leaves out
-------------------------------------

An annual figure often stretches a few weeks of activity across a full year. It also leaves out the risks that matter most. Smart contract bugs, oracle failures, depegs and liquidity crunches can cost more than any yield pays. A vault built on top of a lending market adds automation, and another layer of contracts that can fail.

Before you deposit, find out who is paying you, in which token, and what could stop you from withdrawing.
