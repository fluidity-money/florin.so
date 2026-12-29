:last-updated: 2026-12-29
:seo-title: Florin vs Liquity: Stock Tokens and market pauses
:seo-description: Compare Florin with Liquity V2: Stock Token collateral, governance changes, market pauses, and which borrowing operations remain available.

How does Florin differ from Liquity?
====================================

Florin differs from Liquity in the following ways:

1. New borrowing and normal redemptions are not possible on a paused collateral branch during holiday periods, corporate action periods, and weekends. Urgent redemptions are a separate shutdown mechanism. See below for a UX breakdown of what's enabled and disabled during pause periods.

2. Chainlink liveliness checks only take place with a contract to check for sequencer outages.

3. Collateral branches can be added dynamically by governance.

4. Tokenised governance is not enabled at launch, instead supported by a multicall contract with timelock-based restrictions.

5. Periods when the token is expected to be paused can be configured by governance.

When do pause events happen?
----------------------------

Pauses happen during holiday periods, the weekend, and due to corporate actions including stock
splitting and dividend payments.

The table below includes the planned restriction disabling all batched functionality
while paused, including operations on batch-managed troves and batch liquidations.
These additional batch restrictions are not yet fully enforced by the contracts.
The enabled trove operations below therefore refer to troves outside an interest batch.
All operations remain subject to their normal collateral, debt, oracle, and shutdown
checks, and to the collateral token permitting the required transfers.

.. list-table:: Contract feature availability during pause events
	:header-rows: 1
	:widths: 55 45

	* - Operation
	  - Availability
	* - Opening a trove
	  - Disabled
	* - Adding collateral to a trove
	  - Enabled
	* - Withdrawing collateral
	  - Disabled, except when closing a trove by repaying its entire debt
	* - Withdrawing FUSD (increasing debt)
	  - Disabled
	* - Repaying FUSD
	  - Enabled
	* - Adjusting a trove
	  - Enabled for collateral top-ups and/or repayments, provided no collateral
	    is withdrawn and no debt is added
	    (``collDecrease == 0 && debtIncrease == 0``).
	* - Adjusting a zombie trove
	  - Enabled under the same restrictions as a regular trove adjustment.
	    The resulting debt must still meet the minimum debt requirement.
	* - Adjusting a trove's interest rate
	  - Enabled after the interest-rate adjustment cooldown; disabled during
	    the cooldown because the upfront-fee path requires an unpaused market
	* - Closing a trove
	  - Enabled by repaying the entire debt
	* - Applying pending debt
	  - Enabled
	* - Registering a batch manager or lowering its management fee
	  - Disabled under the planned batch restrictions
	* - Setting the batch manager's annual interest rate
	  - Disabled under the planned batch restrictions
	* - Joining an interest batch
	  - Disabled
	* - Removing or kicking a trove from a batch
	  - Disabled under the planned batch restrictions
	* - Switching a batch manager
	  - Disabled
	* - Adjusting, closing, or applying pending debt to a batch-managed trove
	  - Disabled under the planned batch restrictions
	* - Batch liquidations
	  - Disabled under the planned batch restrictions
	* - Normal collateral redemptions
	  - Disabled for the paused branch
	* - Urgent redemptions
	  - Available only after branch shutdown, not merely because the market is paused;
	    subject to the planned batch restrictions
	* - Stability Pool deposits and withdrawals, including zero-amount reward claims
	  - Disabled, whether or not rewards are claimed
	* - Claiming previously stashed Stability Pool collateral gains with no deposit
	  - Enabled through ``claimAllCollGains``; this path has no market-pause check
	* - Stability Pool yield accrual
	  - Continues during the pause; deposits and withdrawals remain disabled
