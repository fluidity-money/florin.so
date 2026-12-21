-- migrate:up

CREATE TABLE liquity_events_holiday_word_updated (
	id SERIAL PRIMARY KEY,
	created_by TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
	block_hash HASH NOT NULL,
	transaction_hash HASH NOT NULL,
	log_index BIGINT NOT NULL,
	UNIQUE (transaction_hash, log_index),
	block_number INTEGER NOT NULL,
	block_timestamp TIMESTAMP NOT NULL,
	emitter_addr ADDRESS NOT NULL,
	key HUGEINT NOT NULL,
	new_value HUGEINT NOT NULL
);

CREATE INDEX ON liquity_events_holiday_word_updated (emitter_addr, key, block_number DESC, id DESC);

CREATE TABLE liquity_events_stock_market_word_updated (
	id SERIAL PRIMARY KEY,
	created_by TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
	block_hash HASH NOT NULL,
	transaction_hash HASH NOT NULL,
	log_index BIGINT NOT NULL,
	UNIQUE (transaction_hash, log_index),
	block_number INTEGER NOT NULL,
	block_timestamp TIMESTAMP NOT NULL,
	emitter_addr ADDRESS NOT NULL,
	word HUGEINT NOT NULL
);

CREATE INDEX ON liquity_events_stock_market_word_updated (emitter_addr, block_number DESC, id DESC);

-- migrate:down
