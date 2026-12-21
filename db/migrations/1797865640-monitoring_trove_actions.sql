-- migrate:up

CREATE TABLE florin_monitoring_tracked_block_1 (
	id SERIAL PRIMARY KEY CHECK (id = 1),
	created_by TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
	block_height INTEGER NOT NULL CHECK (block_height >= -1)
);

INSERT INTO florin_monitoring_tracked_block_1 (id, block_height)
SELECT 1, block_number - 1
FROM florin_ingestor_checkpointing_1
WHERE id = 1;

CREATE INDEX liquity_events_trove_operation_monitoring_actions_idx
ON liquity_events_trove_operation (block_number, id)
WHERE operation IN (0, 1, 7);

CREATE FUNCTION florin_monitoring_trove_actions_1()
RETURNS TABLE (
	action TEXT,
	collateral HUGEINT,
	debt HUGEINT,
	transaction_hash HASH
)
LANGUAGE plpgsql
VOLATILE
AS $$
DECLARE
	previous_height INTEGER;
	next_ingestor_height INTEGER;
BEGIN
	SELECT tracked.block_height INTO previous_height
	FROM florin_monitoring_tracked_block_1 tracked
	WHERE tracked.id = 1
	FOR UPDATE;

	IF NOT FOUND THEN
		RAISE EXCEPTION 'Missing monitoring cursor row id=1';
	END IF;

	SELECT checkpoint.block_number INTO next_ingestor_height
	FROM florin_ingestor_checkpointing_1 checkpoint
	WHERE checkpoint.id = 1;

	IF NOT FOUND OR next_ingestor_height IS NULL OR next_ingestor_height < 0 THEN
		RAISE EXCEPTION 'Missing or invalid ingestor checkpoint row id=1';
	END IF;
	IF next_ingestor_height - 1 < previous_height THEN
		RAISE EXCEPTION 'Ingestor checkpoint regressed behind monitoring cursor';
	END IF;

	RETURN QUERY
	SELECT
		CASE WHEN event.operation = 1 THEN 'closed' ELSE 'opened' END,
		(CASE WHEN event.operation = 1
			THEN -event.coll_change_from_operation
			ELSE event.coll_change_from_operation
		END)::HUGEINT,
		(CASE WHEN event.operation = 1
			THEN -event.debt_change_from_operation
			ELSE event.debt_change_from_operation + event.debt_increase_from_upfront_fee
		END)::HUGEINT,
		event.transaction_hash
	FROM liquity_events_trove_operation event
	WHERE event.block_number > previous_height
		AND event.block_number < next_ingestor_height
		AND event.operation IN (0, 1, 7)
	ORDER BY event.block_number, event.id;

	UPDATE florin_monitoring_tracked_block_1
	SET block_height = next_ingestor_height - 1
	WHERE id = 1;
END;
$$;

-- migrate:down
