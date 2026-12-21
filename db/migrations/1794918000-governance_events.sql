-- migrate:up

CREATE TABLE liquity_events_operation_queued (
	id SERIAL PRIMARY KEY,
	created_by TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
	block_hash HASH NOT NULL,
	transaction_hash HASH NOT NULL,
	log_index BIGINT NOT NULL,
	UNIQUE (transaction_hash, log_index),
	block_number INTEGER NOT NULL,
	block_timestamp TIMESTAMP NOT NULL,
	emitter_addr ADDRESS NOT NULL,

	digest HASH NOT NULL
);

CREATE TABLE liquity_events_operation_executed (
	id SERIAL PRIMARY KEY,
	created_by TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
	block_hash HASH NOT NULL,
	transaction_hash HASH NOT NULL,
	log_index BIGINT NOT NULL,
	UNIQUE (transaction_hash, log_index),
	block_number INTEGER NOT NULL,
	block_timestamp TIMESTAMP NOT NULL,
	emitter_addr ADDRESS NOT NULL,

	digest HASH NOT NULL
);

CREATE TABLE liquity_events_operation_cancelled (
	id SERIAL PRIMARY KEY,
	created_by TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
	block_hash HASH NOT NULL,
	transaction_hash HASH NOT NULL,
	log_index BIGINT NOT NULL,
	UNIQUE (transaction_hash, log_index),
	block_number INTEGER NOT NULL,
	block_timestamp TIMESTAMP NOT NULL,
	emitter_addr ADDRESS NOT NULL,

	digest HASH NOT NULL
);

CREATE TABLE liquity_events_storage_wiped (
	id SERIAL PRIMARY KEY,
	created_by TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
	block_hash HASH NOT NULL,
	transaction_hash HASH NOT NULL,
	log_index BIGINT NOT NULL,
	UNIQUE (transaction_hash, log_index),
	block_number INTEGER NOT NULL,
	block_timestamp TIMESTAMP NOT NULL,
	emitter_addr ADDRESS NOT NULL
);

CREATE TABLE liquity_events_upgraded (
	id SERIAL PRIMARY KEY,
	created_by TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
	block_hash HASH NOT NULL,
	transaction_hash HASH NOT NULL,
	log_index BIGINT NOT NULL,
	UNIQUE (transaction_hash, log_index),
	block_number INTEGER NOT NULL,
	block_timestamp TIMESTAMP NOT NULL,
	emitter_addr ADDRESS NOT NULL,

	implementation ADDRESS NOT NULL
);

-- migrate:down
