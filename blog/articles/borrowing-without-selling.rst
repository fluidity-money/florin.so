Borrowing without selling: a guide to collateral in DeFi
================================================================

Alice owns 10 SPY tokens, worth $7,000. She needs $3,000 for a car.

She could sell some of her SPY. But then she owns less of it, misses out if the price goes up, and may owe tax on the gain.

Or she could borrow $3,000 and keep all of her SPY. Here is how that works, and what can go wrong.

How it works
--------------------------------------

Alice deposits her 10 SPY into a lending protocol like Florin. This is called her collateral. It stays locked while her loan is open.

Against it, she borrows $3,000 of FUSD. FUSD is a stablecoin, a token meant to always be worth $1, so she can use it like dollars.

Later, she pays back the FUSD plus interest, and gets her SPY back.

In the meantime, her SPY still goes up and down with the market. That is the point of not selling. It also means the risk is still hers.

.. include:: /_includes/borrow-cta.rst

The one number to watch
-----------------------------------------

The protocol needs Alice's SPY to be worth more than her loan. Say it must be worth at least 110% of what she owes. For a $3,000 loan, that is $3,300.

Her 10 SPY are worth $3,300 when SPY is at $330. So $330 is her liquidation price. If SPY falls below it, her loan gets closed.

Today SPY is at $700. It would have to fall by more than half before Alice is in trouble.

Now take Bob. He deposits the same 10 SPY but borrows $5,000. His liquidation price is $550, only 21% below today.

Interest also moves the number up over time. At 7% a year, Alice owes about $3,210 after one year, and her liquidation price is now about $353.

The protocol would let Alice borrow up to about $6,360. But at that amount, her liquidation price would sit right next to today's price. We would rather borrow less than half the maximum and not have to check the price every morning.

What liquidation costs you
---------------------------------------

If SPY falls below Alice's liquidation price, her loan is closed automatically. She keeps the $3,000 she borrowed, but she loses her SPY, which is worth more than that.

There is no warning period. To stay safe, add more SPY or pay back some FUSD while the price is still far from your liquidation price.

Why your interest rate matters
------------------------------------------------

On Florin, you choose your own interest rate. A lower rate is cheaper, but it comes with a risk called redemption.

FUSD is meant to be worth $1. If it ever trades below that, say at $0.99, people can buy it cheaply and swap it with Florin for exactly $1 of SPY. That pulls the price back up to $1.

The SPY for those swaps comes from borrowers, starting with whoever chose the lowest rate. If that is Alice, Florin uses some of her SPY to pay off some of her loan. She does not lose money, because her debt goes down by the same amount. But she borrowed so she could keep her SPY, and now some of it is gone.

We would pick a rate at or a little above the average. Florin shows the average next to the rate, along with your liquidation price, before you open a loan.
