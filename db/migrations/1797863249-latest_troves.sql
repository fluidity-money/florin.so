-- migrate:up

CREATE VIEW florin_latest_troves_1 AS
WITH latest_operation AS (
	SELECT DISTINCT ON (emitter_addr, trove_id) *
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
latest_trove AS (
	SELECT DISTINCT ON (emitter_addr, trove_id) *
	FROM liquity_events_trove_updated
	ORDER BY emitter_addr, trove_id, block_number DESC, id DESC
),
latest_batched_trove AS (
	SELECT DISTINCT ON (emitter_addr, trove_id) *
	FROM liquity_events_batched_trove_updated
	ORDER BY emitter_addr, trove_id, block_number DESC, id DESC
),
latest_batch AS (
	SELECT DISTINCT ON (emitter_addr, interest_batch_manager) *
	FROM liquity_events_batch_updated
	ORDER BY emitter_addr, interest_batch_manager, block_number DESC, id DESC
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
troves AS (
	SELECT
		o.block_hash,
		o.transaction_hash,
		o.block_number,
		o.emitter_addr AS trove_manager,
		o.trove_id,
		owner.owner,
		CASE WHEN mode.operation IN (7, 8)
			THEN DIV(batch.debt * b.batch_debt_shares, NULLIF(batch.total_debt_shares, 0))
			ELSE t.debt
		END AS debt,
		CASE WHEN mode.operation IN (7, 8) THEN b.coll ELSE t.coll END AS coll,
		CASE WHEN mode.operation IN (7, 8) THEN b.stake ELSE t.stake END AS stake,
		CASE WHEN mode.operation IN (7, 8)
			THEN batch.annual_interest_rate
			ELSE t.annual_interest_rate
		END AS annual_interest_rate,
		CASE WHEN mode.operation IN (7, 8)
			THEN b.snapshot_of_total_coll_redist
			ELSE t.snapshot_of_total_coll_redist
		END AS snapshot_of_total_coll_redist,
		CASE WHEN mode.operation IN (7, 8)
			THEN b.snapshot_of_total_debt_redist
			ELSE t.snapshot_of_total_debt_redist
		END AS snapshot_of_total_debt_redist,
		CASE WHEN mode.operation IN (7, 8)
			THEN b.interest_batch_manager
		END AS interest_batch_manager,
		CASE WHEN mode.operation IN (7, 8) AND batch.block_number > o.block_number
			THEN batch.block_timestamp
			ELSE o.block_timestamp
		END AS updated_at,
		o.block_timestamp,
		CASE WHEN mode.operation IN (7, 8)
			THEN batch.annual_management_fee
			ELSE 0::numeric
		END AS annual_management_fee,
		CASE WHEN mode.operation IN (7, 8)
			THEN b.batch_debt_shares
		END AS batch_debt_shares,
		batch.block_number AS batch_block_number,
		batch.block_hash AS batch_block_hash,
		batch.block_timestamp AS batch_block_timestamp
	FROM latest_operation o
	JOIN latest_mode_change mode
		ON mode.emitter_addr = o.emitter_addr
		AND mode.trove_id = o.trove_id
	LEFT JOIN latest_trove t
		ON mode.operation NOT IN (7, 8)
		AND t.emitter_addr = o.emitter_addr
		AND t.trove_id = o.trove_id
		AND t.transaction_hash = o.transaction_hash
		AND t.block_hash = o.block_hash
		AND t.block_number = o.block_number
	LEFT JOIN latest_batched_trove b
		ON mode.operation IN (7, 8)
		AND b.emitter_addr = o.emitter_addr
		AND b.trove_id = o.trove_id
		AND b.transaction_hash = o.transaction_hash
		AND b.block_hash = o.block_hash
		AND b.block_number = o.block_number
	LEFT JOIN latest_batch batch
		ON batch.emitter_addr = b.emitter_addr
		AND batch.interest_batch_manager = b.interest_batch_manager
		AND batch.block_number >= b.block_number
	LEFT JOIN latest_trove_nft nft ON nft.trove_manager = o.emitter_addr
	LEFT JOIN latest_owner owner
		ON owner.trove_nft = nft.trove_nft
		AND owner.token_id = o.trove_id
	WHERE o.operation NOT IN (1, 5)
)
SELECT *
FROM troves
WHERE debt > 0 AND coll > 0;

CREATE VIEW florin_outstanding_batched_troves_1 AS
SELECT *
FROM florin_latest_troves_1
WHERE interest_batch_manager IS NOT NULL
	AND interest_batch_manager <> '0x0000000000000000000000000000000000000000';

-- migrate:down
