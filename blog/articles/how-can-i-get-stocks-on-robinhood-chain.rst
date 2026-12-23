How to buy tokenised stocks on Robinhood Chain
==============================================

Say you want $50 worth of Apple in your crypto wallet. On Robinhood Chain, you can swap crypto for a fraction of the Apple Stock Token (AAPL).

Where card payments are available, you can buy crypto in Robinhood Wallet with a debit or credit card. You then swap that crypto for AAPL. If you already have crypto in a compatible wallet, you can skip the first step and use Uniswap.

Before you move any money
-------------------------

Check `Robinhood's restrictions <https://docs.robinhood.com/rhj/restricted-jurisdictions/>`_ first. Stock Tokens are unavailable in the US, to US persons and to residents of several other countries, including Canada, the UK and Switzerland. The rules apply whichever wallet you use.

The AAPL token tracks Apple's share price. You own a `debt security <https://docs.robinhood.com/rhj/faq/>`_ issued by Robinhood Assets (Jersey) Limited. A custodian holds the shares. Owning the token gives you no shares or voting rights in Apple. You can lose your entire investment.

One difference shows up on dividend day. The issuer reinvests the dividend, so each token tracks a little more Apple stock even if the number of tokens in your wallet stays the same.

Buying AAPL with Robinhood Wallet
---------------------------------

#. **Set up your wallet.** Download `Robinhood Wallet <https://robinhood.com/us/en/support/articles/robinhood-wallet/>`_ for iOS or Android. It's separate from the brokerage app. Tap **Create new wallet**, back it up and keep your recovery phrase private.

#. **Find AAPL.** From **Home**, tap **Swap**. On the receiving side, choose **Robinhood Chain** and look for **Apple • Robinhood Token**. Anyone can copy a ticker. Match the full contract address to the one in `Robinhood's token list <https://docs.robinhood.com/chain/contracts/>`_.

#. **Choose how to pay.** Check which crypto and network you can use for the swap. Go to **Home**, tap **Buy** and look for the same combination. If the provider offers `card payments <https://robinhood.com/us/en/support/articles/send-receive-and-swap-crypto/>`_, review the fee before paying. If you already hold the crypto elsewhere, use **Receive** and match the networks at both ends.

#. **Get a quote.** Once your funds arrive, return to **Swap**. Select your payment token and the verified AAPL token. Enter the amount and tap **Review**. Check the amount of AAPL you'll receive and the network fee. Robinhood Wallet `covers that fee on eligible swaps <https://robinhood.com/int/en/crypto/wallet/>`_. Otherwise, you may need ETH on Robinhood Chain.

What does $50 buy?
------------------

Suppose you pay with USDG, a stablecoin designed to track the US dollar. Here are two example quotes for 50 USDG, before any extra fees.

* **0.20 AAPL** works out to 250 USDG per token.
* **0.19 AAPL** works out to about 263 USDG per token.

The difference looks small, but the second quote gives you **5% fewer tokens** for the same money.

If you're buying on Sunday, the last price you see for Apple shares might be Friday's close. The token can keep trading over the weekend and its `price can drift <https://docs.robinhood.com/rhj/price-deviations/>`_ when few people are trading.

For an estimated quote, check **Max slippage**. That's how far the price can move against you before the swap fails. If you accept the quote, choose **Swipe to swap**. Check your AAPL balance once the trade confirms.

Buying SPY with an existing wallet
----------------------------------

You can also buy tokens linked to exchange-traded funds (ETFs). For example, the SPY token tracks the SPDR S&P 500 ETF Trust. Here's how to swap USDG for SPY on `Uniswap <https://blog.uniswap.org/robinhood-chain-is-live>`_.

#. `Add Robinhood Chain <https://docs.robinhood.com/chain/add-network-to-wallet/>`_ to your wallet. Select mainnet, chain ID **4663**. If your funds are on another network, use a `supported bridge <https://docs.robinhood.com/chain/bridging/>`_ to move them across. Keep some ETH on Robinhood Chain for network fees.

#. Connect your wallet to the `Uniswap web app <https://app.uniswap.org/swap>`_. Select USDG to sell on Robinhood Chain. Copy the SPY contract address from `Robinhood's token list`_ and paste it into the search box for the token you're buying.

#. Enter the amount and select **Swap**. Review the quote and fees, then select **Confirm swap**. If Uniswap asks for permission to spend USDG, check the spending limit before approving. That permission alone won't buy you SPY.

#. Confirm the swap in your wallet. Once it succeeds, check your SPY balance. If it hasn't updated, use `View on Explorer <https://support.uniswap.org/hc/en-us/articles/8370549680909-How-to-swap-tokens-with-the-Uniswap-web-app>`_ to check the transaction before trying again.

Trying Florin with testnet SPY
------------------------------

If you just want to see how borrowing against SPY works, you can skip the purchase. Get free SPY from the `Florin faucet <https://faucet.florin.so/>`_ on Robinhood Chain **testnet**. These tokens have no monetary value.

Enter 10 testnet SPY as collateral and set the loan to 2,000 FUSD, Florin's dollar stablecoin. Now change just the loan to 4,000 FUSD. The liquidation price moves closer to the current SPY price. That means a smaller fall in SPY could cost you your collateral. You can try both amounts without opening a loan.

.. include:: /_includes/borrow-cta.rst
