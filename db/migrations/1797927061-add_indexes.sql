-- migrate:up

CREATE INDEX florin_trove_operation_latest_idx
	ON liquity_events_trove_operation
	(emitter_addr, trove_id, block_number DESC, id DESC);

CREATE INDEX florin_trove_mode_latest_idx
	ON liquity_events_trove_operation
	(emitter_addr, trove_id, block_number DESC, id DESC)
	WHERE operation IN (0, 1, 5, 7, 8, 9);

CREATE INDEX florin_trove_owner_latest_idx
	ON liquity_events_trove_nft_transfer
	(emitter_addr, token_id, block_number DESC, id DESC)
	INCLUDE (to_address);

CREATE INDEX florin_batch_latest_idx
	ON liquity_events_batch_updated
	(emitter_addr, interest_batch_manager, block_number DESC, id DESC);

CREATE INDEX florin_batched_trove_latest_idx
	ON liquity_events_batched_trove_updated
	(emitter_addr, trove_id, block_number DESC, id DESC);

CREATE INDEX florin_trove_snapshot_join_idx
	ON liquity_events_trove_updated
	(emitter_addr, trove_id, transaction_hash);

CREATE INDEX florin_batched_snapshot_join_idx
	ON liquity_events_batched_trove_updated
	(emitter_addr, trove_id, transaction_hash);

-- migrate:down
