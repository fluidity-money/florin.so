-- migrate:up

CREATE OR REPLACE VIEW florin_outstanding_positions_1 AS
WITH latest_operation AS (
	SELECT DISTINCT ON (emitter_addr, trove_id)
		id,
		block_hash,
		transaction_hash,
		block_number,
		block_timestamp,
		emitter_addr,
		trove_id,
		operation,
		annual_interest_rate
	FROM liquity_events_trove_operation
	ORDER BY emitter_addr, trove_id, block_number DESC, id DESC
),
latest_mode_change AS (
	SELECT DISTINCT ON (emitter_addr, trove_id)
		emitter_addr,
		trove_id,
		operation
	FROM liquity_events_trove_operation
	WHERE operation IN (0, 1, 5, 7, 8, 9)
	ORDER BY emitter_addr, trove_id, block_number DESC, id DESC
),
latest_batch AS (
	SELECT DISTINCT ON (emitter_addr, interest_batch_manager)
		emitter_addr,
		interest_batch_manager,
		debt,
		annual_interest_rate,
		total_debt_shares,
		block_number,
		block_timestamp
	FROM liquity_events_batch_updated
	ORDER BY emitter_addr, interest_batch_manager, block_number DESC, id DESC
),
latest_batched_trove AS (
	SELECT DISTINCT ON (emitter_addr, trove_id)
		emitter_addr,
		trove_id,
		interest_batch_manager,
		batch_debt_shares
	FROM liquity_events_batched_trove_updated
	ORDER BY emitter_addr, trove_id, block_number DESC, id DESC
),
latest_trove_nft AS (
	SELECT DISTINCT ON (emitter_addr)
		emitter_addr AS trove_manager,
		new_trove_nft_address AS trove_nft
	FROM liquity_events_trove_nft_address_changed
	ORDER BY emitter_addr, block_number DESC, id DESC
),
latest_owner AS (
	SELECT DISTINCT ON (emitter_addr, token_id)
		emitter_addr AS trove_nft,
		token_id,
		to_address AS owner
	FROM liquity_events_trove_nft_transfer
	ORDER BY emitter_addr, token_id, block_number DESC, id DESC
),
positions AS (
	SELECT
		o.block_hash,
		o.transaction_hash,
		o.block_number,
		o.emitter_addr AS trove_manager,
		o.trove_id,
		owner.owner,
		CASE
			WHEN mode.operation IN (7, 8) AND b.trove_id IS NOT NULL THEN
				TRUNC(batch.debt * b.batch_debt_shares / NULLIF(batch.total_debt_shares, 0))
			ELSE t.debt
		END AS debt,
		COALESCE(t.coll, b.coll) AS coll,
		COALESCE(t.stake, b.stake) AS stake,
		CASE
			WHEN mode.operation IN (7, 8) THEN batch.annual_interest_rate
			ELSE COALESCE(t.annual_interest_rate, o.annual_interest_rate)
		END AS annual_interest_rate,
		COALESCE(t.snapshot_of_total_coll_redist, b.snapshot_of_total_coll_redist)
			AS snapshot_of_total_coll_redist,
		COALESCE(t.snapshot_of_total_debt_redist, b.snapshot_of_total_debt_redist)
			AS snapshot_of_total_debt_redist,
		CASE
			WHEN mode.operation IN (7, 8) THEN batched.interest_batch_manager
		END AS interest_batch_manager,
		CASE
			WHEN mode.operation IN (7, 8) AND batch.block_number > o.block_number THEN
				batch.block_timestamp
			ELSE o.block_timestamp
		END AS updated_at,
		o.block_timestamp
	FROM latest_operation o
	JOIN latest_mode_change mode
		ON mode.emitter_addr = o.emitter_addr
		AND mode.trove_id = o.trove_id
	LEFT JOIN liquity_events_trove_updated t
		ON t.emitter_addr = o.emitter_addr
		AND t.trove_id = o.trove_id
		AND t.transaction_hash = o.transaction_hash
	LEFT JOIN liquity_events_batched_trove_updated b
		ON b.emitter_addr = o.emitter_addr
		AND b.trove_id = o.trove_id
		AND b.transaction_hash = o.transaction_hash
	LEFT JOIN latest_batched_trove batched
		ON batched.emitter_addr = o.emitter_addr
		AND batched.trove_id = o.trove_id
	LEFT JOIN latest_batch batch
		ON batch.emitter_addr = batched.emitter_addr
		AND batch.interest_batch_manager = batched.interest_batch_manager
	LEFT JOIN latest_trove_nft nft ON nft.trove_manager = o.emitter_addr
	LEFT JOIN latest_owner owner
		ON owner.trove_nft = nft.trove_nft
		AND owner.token_id = o.trove_id
	WHERE o.operation NOT IN (1, 5)
)
SELECT *
FROM positions
WHERE debt > 0 AND coll > 0;

CREATE OR REPLACE VIEW liquidations_current_positions_1 AS
	SELECT
		trove_id AS id,
		coll AS collateral,
		debt,
		annual_interest_rate AS interest_rate,
		updated_at
	FROM florin_outstanding_positions_1;

-- migrate:down
