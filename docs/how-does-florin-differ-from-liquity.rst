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

What is allowed during a pause?
-------------------------------

Pauses happen during holiday periods, the weekend, and due to corporate actions including stock
splitting and dividend payments.

The table below describes the current contract checks, not a blanket restriction on
all batch-related functionality. Unless otherwise qualified, the same pause behavior
applies to standalone and batch-managed troves. "Enabled" means that a market pause
alone does not block the function; normal permissions, collateral, debt, oracle, and
shutdown checks still apply, as do the collateral token's transfer restrictions.
Function names containing ``Bold`` refer to FUSD in Florin.

.. list-table:: Contract feature availability during pause events
	:header-rows: 1
	:widths: 55 45

	* - Operation and function
	  - Availability
	* - Opening a trove: ``BorrowerOperations.openTrove``
	  - Disabled through ``_openTrove`` → ``_requireOraclesLive``.
	* - Opening a batch-managed trove: ``BorrowerOperations.openTroveAndJoinInterestBatchManager``
	  - Disabled through ``_openTrove`` → ``_requireOraclesLive``.
	* - Adding collateral: ``BorrowerOperations.addColl``
	  - Disabled through ``_adjustTrove`` → ``_requireOraclesLive``, including
	    collateral-only top-ups.
	* - Withdrawing collateral: ``BorrowerOperations.withdrawColl``
	  - Disabled through ``_adjustTrove`` → ``_requireOraclesLive``.
	* - Borrowing more FUSD: ``BorrowerOperations.withdrawBold``
	  - Disabled through ``_adjustTrove`` → ``_requireOraclesLive``.
	* - Repaying FUSD: ``BorrowerOperations.repayBold``
	  - Disabled through ``_adjustTrove`` → ``_requireOraclesLive``.
	    Full repayment through ``closeTrove`` remains available.
	* - Adjusting a trove: ``BorrowerOperations.adjustTrove``
	  - Disabled through ``_adjustTrove`` → ``_requireOraclesLive``, even when
	    only adding collateral and/or repaying debt.
	* - Adjusting a zombie trove: ``BorrowerOperations.adjustZombieTrove``
	  - Disabled through ``_adjustTrove`` → ``_requireOraclesLive``, including
	    defensive adjustments.
	* - Changing an individual rate: ``BorrowerOperations.adjustTroveInterestRate``
	  - Enabled at or after the interest-rate adjustment cooldown ends, for troves
	    outside a batch. During the cooldown, ``_applyUpfrontFee`` calls
	    ``_requireOraclesLive`` and blocks the change.
	* - Closing a trove: ``BorrowerOperations.closeTrove``
	  - Enabled, including for batch-managed troves, by repaying the entire debt.
	    Before shutdown, the resulting system collateral ratio must meet ``CCR``.
	* - Applying pending debt: ``BorrowerOperations.applyPendingDebt``
	  - Enabled, including for batch-managed troves; disabled after branch shutdown.
	* - Setting an individual delegate: ``BorrowerOperations.setInterestIndividualDelegate``
	  - Disabled by ``_requireOraclesLive``, even if the trove is not in a batch.
	* - Removing an individual delegate: ``BorrowerOperations.removeInterestIndividualDelegate``
	  - Enabled; no market-pause check.
	* - Registering a batch manager: ``BorrowerOperations.registerBatchManager``
	  - Enabled; no market-pause check. Registration remains blocked after shutdown.
	* - Lowering a management fee: ``BorrowerOperations.lowerBatchManagementFee``
	  - Disabled by ``_requireOraclesLive``.
	* - Changing a batch rate: ``BorrowerOperations.setBatchManagerAnnualInterestRate``
	  - Disabled by ``_requireOraclesLive``, including after the cooldown.
	* - Joining an interest batch: ``BorrowerOperations.setInterestBatchManager``
	  - Disabled by ``_requireOraclesLive``.
	* - Leaving an interest batch: ``BorrowerOperations.removeFromBatch``
	  - Disabled through ``_removeFromBatch`` → ``_requireOraclesLive``, even
	    if the rate is unchanged or the cooldown has ended.
	* - Kicking a trove from a batch: ``BorrowerOperations.kickFromBatch``
	  - Disabled through ``_removeFromBatch`` → ``_requireOraclesLive``.
	* - Switching batch managers: ``BorrowerOperations.switchBatchManager``
	  - Disabled through ``removeFromBatch`` and ``setInterestBatchManager``.
	* - Liquidating troves: ``TroveManager.batchLiquidateTroves``
	  - Enabled, including for batch-managed troves; no market-pause check.
	* - Normal redemptions: ``CollateralRegistry.redeemCollateral`` /
	    ``TroveManager.redeemCollateral``
	  - Disabled for the paused branch. The registry skips it using
	    ``getUnbackedPortionPriceAndRedeemability``; the TroveManager also checks
	    ``_requireStockNotPausedOracle``. Other redeemable branches remain eligible.
	* - Urgent redemptions: ``TroveManager.urgentRedemption``
	  - Enabled only after branch shutdown, including for batch-managed troves.
	    A market pause alone does not enable urgent redemptions or block them
	    after shutdown.
	* - Depositing into the Stability Pool: ``StabilityPool.provideToSP``
	  - Disabled by ``_requireStockMarketUnpaused``, with either value of ``_doClaim``.
	* - Withdrawing or claiming rewards: ``StabilityPool.withdrawFromSP``
	  - Disabled by ``_requireStockMarketUnpaused``, including zero-amount calls
	    and either value of ``_doClaim``.
	* - Claiming stashed collateral: ``StabilityPool.claimAllCollGains``
	  - Enabled when the caller has no deposit and nonzero stashed collateral;
	    no market-pause check.
	* - Stability Pool liquidation offsets: ``StabilityPool.offset``
	  - Enabled when called by the TroveManager; no market-pause check.
	* - Stability Pool yield distribution: ``StabilityPool.triggerBoldRewards``
	  - Enabled when called by the ActivePool; no market-pause check.
	    Yield accrual continues during a market pause, but ``provideToSP`` and
	    ``withdrawFromSP`` remain blocked.
