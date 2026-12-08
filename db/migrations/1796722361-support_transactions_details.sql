-- migrate:up

-- Preserve exact raw integers as JSON strings and expose GraphQL field names.
-- Participants mean event sender/receiver, not the transaction signer.
CREATE VIEW florin_support_events_1 AS
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityActivePoolAddressAddedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'newActivePoolAddress', e.new_active_pool_address
	) AS payload
FROM liquity_events_active_pool_address_added e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityActivePoolAddressChangedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'newActivePoolAddress', e.new_active_pool_address
	) AS payload
FROM liquity_events_active_pool_address_changed e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityActivePoolBoldDebtUpdatedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'recordedDebtSum', e.recorded_debt_sum::text
	) AS payload
FROM liquity_events_active_pool_bold_debt_updated e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityActivePoolCollBalanceUpdatedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'collBalance', e.coll_balance::text
	) AS payload
FROM liquity_events_active_pool_coll_balance_updated e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityAddManagerUpdatedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'troveId', e.trove_id::text,
		'newAddManager', e.new_add_manager
	) AS payload
FROM liquity_events_add_manager_updated e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityBUpdatedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'b', e.b::text,
		'scale', e.scale::text
	) AS payload
FROM liquity_events_b_updated e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityBaseRateUpdatedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'baseRate', e.base_rate::text
	) AS payload
FROM liquity_events_base_rate_updated e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityBatchUpdatedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'interestBatchManager', e.interest_batch_manager,
		'operation', e.operation,
		'debt', e.debt::text,
		'coll', e.coll::text,
		'annualInterestRate', e.annual_interest_rate::text,
		'annualManagementFee', e.annual_management_fee::text,
		'totalDebtShares', e.total_debt_shares::text,
		'debtIncreaseFromUpfrontFee', e.debt_increase_from_upfront_fee::text
	) AS payload
FROM liquity_events_batch_updated e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityBatchedTroveUpdatedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'troveId', e.trove_id::text,
		'interestBatchManager', e.interest_batch_manager,
		'batchDebtShares', e.batch_debt_shares::text,
		'coll', e.coll::text,
		'stake', e.stake::text,
		'snapshotOfTotalCollRedist', e.snapshot_of_total_coll_redist::text,
		'snapshotOfTotalDebtRedist', e.snapshot_of_total_debt_redist::text
	) AS payload
FROM liquity_events_batched_trove_updated e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityBoldTokenAddressChangedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'newBoldTokenAddress', e.new_bold_token_address
	) AS payload
FROM liquity_events_bold_token_address_changed e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityBoldTokenApprovalEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'owner', e.owner,
		'spender', e.spender,
		'value', e.value::text
	) AS payload
FROM liquity_events_bold_token_approval e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityBoldTokenTransferEvent'::text AS event_type,
	ARRAY[LOWER(e.from_address::text), LOWER(e.to_address::text)]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'fromAddress', e.from_address,
		'toAddress', e.to_address,
		'value', e.value::text
	) AS payload
FROM liquity_events_bold_token_transfer e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityBorrowerOperationsAddressAddedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'newBorrowerOperationsAddress', e.new_borrower_operations_address
	) AS payload
FROM liquity_events_borrower_operations_address_added e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityBorrowerOperationsAddressChangedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'newBorrowerOperationsAddress', e.new_borrower_operations_address
	) AS payload
FROM liquity_events_borrower_operations_address_changed e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityCollBalanceUpdatedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'account', e.account,
		'newBalance', e.new_balance::text
	) AS payload
FROM liquity_events_coll_balance_updated e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityCollSentEvent'::text AS event_type,
	ARRAY[LOWER(e.to_address::text)]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'toAddress', e.to_address,
		'amount', e.amount::text
	) AS payload
FROM liquity_events_coll_sent e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityCollSurplusPoolAddressChangedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'collSurplusPoolAddress', e.coll_surplus_pool_address
	) AS payload
FROM liquity_events_coll_surplus_pool_address_changed e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityCollTokenAddressChangedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'newCollTokenAddress', e.new_coll_token_address
	) AS payload
FROM liquity_events_coll_token_address_changed e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityCollateralRegistryAddressChangedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'collateralRegistryAddress', e.collateral_registry_address
	) AS payload
FROM liquity_events_collateral_registry_address_changed e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityDefaultPoolAddressChangedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'newDefaultPoolAddress', e.new_default_pool_address
	) AS payload
FROM liquity_events_default_pool_address_changed e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityDefaultPoolBoldDebtUpdatedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'boldDebt', e.bold_debt::text
	) AS payload
FROM liquity_events_default_pool_bold_debt_updated e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityDefaultPoolCollBalanceUpdatedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'collBalance', e.coll_balance::text
	) AS payload
FROM liquity_events_default_pool_coll_balance_updated e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityDepositOperationEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'depositor', e.depositor,
		'operation', e.operation,
		'depositLossSinceLastOperation', e.deposit_loss_since_last_operation::text,
		'topUpOrWithdrawal', e.top_up_or_withdrawal::text,
		'yieldGainSinceLastOperation', e.yield_gain_since_last_operation::text,
		'yieldGainClaimed', e.yield_gain_claimed::text,
		'ethGainSinceLastOperation', e.eth_gain_since_last_operation::text,
		'ethGainClaimed', e.eth_gain_claimed::text
	) AS payload
FROM liquity_events_deposit_operation e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityDepositUpdatedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'depositor', e.depositor,
		'newDeposit', e.new_deposit::text,
		'stashedColl', e.stashed_coll::text,
		'snapshotP', e.snapshot_p::text,
		'snapshotS', e.snapshot_s::text,
		'snapshotB', e.snapshot_b::text,
		'snapshotScale', e.snapshot_scale::text
	) AS payload
FROM liquity_events_deposit_updated e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityGasPoolAddressChangedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'gasPoolAddress', e.gas_pool_address
	) AS payload
FROM liquity_events_gas_pool_address_changed e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityHintHelpersAddressChangedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'hintHelpersAddress', e.hint_helpers_address
	) AS payload
FROM liquity_events_hint_helpers_address_changed e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityInterestRouterAddressChangedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'interestRouterAddress', e.interest_router_address
	) AS payload
FROM liquity_events_interest_router_address_changed e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityLastFeeOpTimeUpdatedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'lastFeeOpTime', e.last_fee_op_time::text
	) AS payload
FROM liquity_events_last_fee_op_time_updated e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityLastGoodPriceUpdatedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'lastGoodPrice', e.last_good_price::text
	) AS payload
FROM liquity_events_last_good_price_updated e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityLiquidationEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'debtOffsetBySp', e.debt_offset_by_sp::text,
		'debtRedistributed', e.debt_redistributed::text,
		'boldGasCompensation', e.bold_gas_compensation::text,
		'collGasCompensation', e.coll_gas_compensation::text,
		'collSentToSp', e.coll_sent_to_sp::text,
		'collRedistributed', e.coll_redistributed::text,
		'collSurplus', e.coll_surplus::text,
		'lEth', e.l_eth::text,
		'lBoldDebt', e.l_bold_debt::text,
		'price', e.price::text
	) AS payload
FROM liquity_events_liquidation e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityMetadataNftAddressChangedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'metadataNftAddress', e.metadata_nft_address
	) AS payload
FROM liquity_events_metadata_nft_address_changed e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityMultiTroveGetterAddressChangedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'multiTroveGetterAddress', e.multi_trove_getter_address
	) AS payload
FROM liquity_events_multi_trove_getter_address_changed e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityOperationCancelledEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'digest', e.digest
	) AS payload
FROM liquity_events_operation_cancelled e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityOperationExecutedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'digest', e.digest
	) AS payload
FROM liquity_events_operation_executed e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityOperationQueuedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'digest', e.digest
	) AS payload
FROM liquity_events_operation_queued e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityOwnershipTransferredEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'previousOwner', e.previous_owner,
		'newOwner', e.new_owner
	) AS payload
FROM liquity_events_ownership_transferred e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityPUpdatedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'p', e.p::text
	) AS payload
FROM liquity_events_p_updated e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityPriceFeedAddressChangedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'newPriceFeedAddress', e.new_price_feed_address
	) AS payload
FROM liquity_events_price_feed_address_changed e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityRedemptionEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'attemptedBoldAmount', e.attempted_bold_amount::text,
		'actualBoldAmount', e.actual_bold_amount::text,
		'ethSent', e.eth_sent::text,
		'ethFee', e.eth_fee::text,
		'price', e.price::text,
		'redemptionPrice', e.redemption_price::text
	) AS payload
FROM liquity_events_redemption e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityRedemptionFeePaidToTroveEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'troveId', e.trove_id::text,
		'ethFee', e.eth_fee::text
	) AS payload
FROM liquity_events_redemption_fee_paid_to_trove e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityRemoveManagerAndReceiverUpdatedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'troveId', e.trove_id::text,
		'newRemoveManager', e.new_remove_manager,
		'newReceiver', e.new_receiver
	) AS payload
FROM liquity_events_remove_manager_and_receiver_updated e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquitySUpdatedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		's', e.s::text,
		'scale', e.scale::text
	) AS payload
FROM liquity_events_s_updated e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityScaleUpdatedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'currentScale', e.current_scale::text
	) AS payload
FROM liquity_events_scale_updated e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityShutDownFromOracleFailureEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'failedOracleAddr', e.failed_oracle_addr
	) AS payload
FROM liquity_events_shut_down_from_oracle_failure e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquitySortedTrovesAddressChangedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'sortedTrovesAddress', e.sorted_troves_address
	) AS payload
FROM liquity_events_sorted_troves_address_changed e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityStabilityPoolAddressAddedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'newStabilityPoolAddress', e.new_stability_pool_address
	) AS payload
FROM liquity_events_stability_pool_address_added e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityStabilityPoolAddressChangedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'stabilityPoolAddress', e.stability_pool_address
	) AS payload
FROM liquity_events_stability_pool_address_changed e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityStabilityPoolBoldBalanceUpdatedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'newBalance', e.new_balance::text
	) AS payload
FROM liquity_events_stability_pool_bold_balance_updated e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityStabilityPoolCollBalanceUpdatedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'newBalance', e.new_balance::text
	) AS payload
FROM liquity_events_stability_pool_coll_balance_updated e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityStorageWipedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr
	) AS payload
FROM liquity_events_storage_wiped e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityTroveManagerAddressAddedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'newTroveManagerAddress', e.new_trove_manager_address
	) AS payload
FROM liquity_events_trove_manager_address_added e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityTroveManagerAddressChangedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'newTroveManagerAddress', e.new_trove_manager_address
	) AS payload
FROM liquity_events_trove_manager_address_changed e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityTroveNftAddressChangedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'newTroveNftAddress', e.new_trove_nft_address
	) AS payload
FROM liquity_events_trove_nft_address_changed e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityTroveNftApprovalEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'owner', e.owner,
		'approved', e.approved,
		'tokenId', e.token_id::text
	) AS payload
FROM liquity_events_trove_nft_approval e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityTroveNftApprovalForAllEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'owner', e.owner,
		'operator', e.operator,
		'approved', e.approved
	) AS payload
FROM liquity_events_trove_nft_approval_for_all e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityTroveNftTransferEvent'::text AS event_type,
	ARRAY[LOWER(e.from_address::text), LOWER(e.to_address::text)]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'fromAddress', e.from_address,
		'toAddress', e.to_address,
		'tokenId', e.token_id::text
	) AS payload
FROM liquity_events_trove_nft_transfer e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityTroveOperationEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'troveId', e.trove_id::text,
		'operation', e.operation,
		'annualInterestRate', e.annual_interest_rate::text,
		'debtIncreaseFromRedist', e.debt_increase_from_redist::text,
		'debtIncreaseFromUpfrontFee', e.debt_increase_from_upfront_fee::text,
		'debtChangeFromOperation', e.debt_change_from_operation::text,
		'collIncreaseFromRedist', e.coll_increase_from_redist::text,
		'collChangeFromOperation', e.coll_change_from_operation::text
	) AS payload
FROM liquity_events_trove_operation e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityTroveUpdatedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'troveId', e.trove_id::text,
		'debt', e.debt::text,
		'coll', e.coll::text,
		'stake', e.stake::text,
		'annualInterestRate', e.annual_interest_rate::text,
		'snapshotOfTotalCollRedist', e.snapshot_of_total_coll_redist::text,
		'snapshotOfTotalDebtRedist', e.snapshot_of_total_debt_redist::text
	) AS payload
FROM liquity_events_trove_updated e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityUpgradedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'implementation', e.implementation
	) AS payload
FROM liquity_events_upgraded e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'LiquityWethAddressChangedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'wethAddress', e.weth_address
	) AS payload
FROM liquity_events_weth_address_changed e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'YearnApprovalEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'owner', e.owner,
		'spender', e.spender,
		'value', e.value::text
	) AS payload
FROM yearn_events_approval e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'YearnDebtPurchasedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'strategy', e.strategy,
		'amount', e.amount::text
	) AS payload
FROM yearn_events_debt_purchased e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'YearnDebtUpdatedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'strategy', e.strategy,
		'currentDebt', e.current_debt::text,
		'newDebt', e.new_debt::text
	) AS payload
FROM yearn_events_debt_updated e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'YearnDepositEvent'::text AS event_type,
	ARRAY[LOWER(e.sender::text)]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'sender', e.sender,
		'owner', e.owner,
		'assets', e.assets::text,
		'shares', e.shares::text
	) AS payload
FROM yearn_events_deposit e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'YearnFactoryShutdownEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr
	) AS payload
FROM yearn_events_factory_shutdown e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'YearnGovernanceTransferredEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'previousGovernance', e.previous_governance,
		'newGovernance', e.new_governance
	) AS payload
FROM yearn_events_governance_transferred e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'YearnNewVaultEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'vaultAddress', e.vault_address,
		'asset', e.asset
	) AS payload
FROM yearn_events_new_vault e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'YearnRemovedCustomProtocolFeeEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'vault', e.vault
	) AS payload
FROM yearn_events_removed_custom_protocol_fee e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'YearnRoleSetEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'account', e.account,
		'role', e.role::text
	) AS payload
FROM yearn_events_role_set e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'YearnShutdownEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr
	) AS payload
FROM yearn_events_shutdown e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'YearnStrategyChangedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'strategy', e.strategy,
		'changeType', e.change_type::text
	) AS payload
FROM yearn_events_strategy_changed e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'YearnStrategyReportedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'strategy', e.strategy,
		'gain', e.gain::text,
		'loss', e.loss::text,
		'currentDebt', e.current_debt::text,
		'protocolFees', e.protocol_fees::text,
		'totalFees', e.total_fees::text,
		'totalRefunds', e.total_refunds::text
	) AS payload
FROM yearn_events_strategy_reported e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'YearnTransferEvent'::text AS event_type,
	ARRAY[LOWER(e.sender::text), LOWER(e.receiver::text)]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'sender', e.sender,
		'receiver', e.receiver,
		'value', e.value::text
	) AS payload
FROM yearn_events_transfer e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'YearnUpdateAccountantEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'accountant', e.accountant
	) AS payload
FROM yearn_events_update_accountant e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'YearnUpdateAutoAllocateEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'autoAllocate', e.auto_allocate
	) AS payload
FROM yearn_events_update_auto_allocate e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'YearnUpdateCustomProtocolFeeEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'vault', e.vault,
		'newCustomProtocolFee', e.new_custom_protocol_fee
	) AS payload
FROM yearn_events_update_custom_protocol_fee e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'YearnUpdateDefaultQueueEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'newDefaultQueue', e.new_default_queue
	) AS payload
FROM yearn_events_update_default_queue e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'YearnUpdateDepositHookEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'depositHook', e.deposit_hook
	) AS payload
FROM yearn_events_update_deposit_hook e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'YearnUpdateDepositLimitEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'depositLimit', e.deposit_limit::text
	) AS payload
FROM yearn_events_update_deposit_limit e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'YearnUpdateFutureRoleManagerEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'futureRoleManager', e.future_role_manager
	) AS payload
FROM yearn_events_update_future_role_manager e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'YearnUpdateMinimumTotalIdleEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'minimumTotalIdle', e.minimum_total_idle::text
	) AS payload
FROM yearn_events_update_minimum_total_idle e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'YearnUpdatePausedEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'paused', e.paused
	) AS payload
FROM yearn_events_update_paused e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'YearnUpdatePendingGovernanceEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'newPendingGovernance', e.new_pending_governance
	) AS payload
FROM yearn_events_update_pending_governance e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'YearnUpdateProfitMaxUnlockTimeEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'profitMaxUnlockTime', e.profit_max_unlock_time::text
	) AS payload
FROM yearn_events_update_profit_max_unlock_time e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'YearnUpdateProtocolFeeBpsEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'oldFeeBps', e.old_fee_bps,
		'newFeeBps', e.new_fee_bps
	) AS payload
FROM yearn_events_update_protocol_fee_bps e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'YearnUpdateProtocolFeeRecipientEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'oldFeeRecipient', e.old_fee_recipient,
		'newFeeRecipient', e.new_fee_recipient
	) AS payload
FROM yearn_events_update_protocol_fee_recipient e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'YearnUpdateRoleManagerEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'roleManager', e.role_manager
	) AS payload
FROM yearn_events_update_role_manager e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'YearnUpdateTransferHookEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'transferHook', e.transfer_hook
	) AS payload
FROM yearn_events_update_transfer_hook e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'YearnUpdateUseDefaultQueueEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'useDefaultQueue', e.use_default_queue
	) AS payload
FROM yearn_events_update_use_default_queue e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'YearnUpdateWithdrawHookEvent'::text AS event_type,
	ARRAY[]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'withdrawHook', e.withdraw_hook
	) AS payload
FROM yearn_events_update_withdraw_hook e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'YearnUpdatedMaxDebtForStrategyEvent'::text AS event_type,
	ARRAY[LOWER(e.sender::text)]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'sender', e.sender,
		'strategy', e.strategy,
		'newDebt', e.new_debt::text
	) AS payload
FROM yearn_events_updated_max_debt_for_strategy e
UNION ALL
SELECT e.id, e.block_hash, e.transaction_hash, e.block_number, e.emitter_addr,
	'YearnWithdrawEvent'::text AS event_type,
	ARRAY[LOWER(e.sender::text), LOWER(e.receiver::text)]::text[] AS participants,
	jsonb_build_object(
		'id', e.id,
		'createdBy', e.created_by::text,
		'blockHash', e.block_hash,
		'transactionHash', e.transaction_hash,
		'blockNumber', e.block_number,
		'emitterAddr', e.emitter_addr,
		'sender', e.sender,
		'receiver', e.receiver,
		'owner', e.owner,
		'assets', e.assets::text,
		'shares', e.shares::text
	) AS payload
FROM yearn_events_withdraw e;

-- Page matching transactions first, then include all their indexed events.
CREATE FUNCTION florin_support_transactions_details_1(
	p_address text,
	p_emitter_addr text DEFAULT NULL,
	p_block_hash text DEFAULT NULL,
	p_transaction_hash text DEFAULT NULL,
	p_from_block integer DEFAULT NULL,
	p_to_block integer DEFAULT NULL,
	p_limit integer DEFAULT 100,
	p_offset integer DEFAULT 0
)
RETURNS TABLE (
	transaction_hash text,
	block_hash text,
	block_number integer,
	events jsonb
)
LANGUAGE sql STABLE AS $$
	WITH matching AS (
		SELECT DISTINCT e.transaction_hash, e.block_hash, e.block_number
		FROM florin_support_events_1 e
		WHERE LOWER(p_address) = ANY(e.participants)
			AND (p_emitter_addr IS NULL OR LOWER(e.emitter_addr::text) = LOWER(p_emitter_addr))
			AND (p_block_hash IS NULL OR LOWER(e.block_hash::text) = LOWER(p_block_hash))
			AND (p_transaction_hash IS NULL OR LOWER(e.transaction_hash::text) = LOWER(p_transaction_hash))
			AND (p_from_block IS NULL OR e.block_number >= p_from_block)
			AND (p_to_block IS NULL OR e.block_number <= p_to_block)
		ORDER BY e.block_number DESC, e.transaction_hash, e.block_hash
		LIMIT p_limit OFFSET p_offset
	)
	SELECT m.transaction_hash::text, m.block_hash::text, m.block_number,
		jsonb_agg(
			jsonb_build_object('type', e.event_type, 'data', e.payload)
			ORDER BY e.event_type, e.id
		)
	FROM matching m
	JOIN florin_support_events_1 e
		ON e.transaction_hash = m.transaction_hash AND e.block_hash = m.block_hash
	GROUP BY m.transaction_hash, m.block_hash, m.block_number
	ORDER BY m.block_number DESC, m.transaction_hash, m.block_hash;
$$;

-- migrate:down
-- Forward-only.
