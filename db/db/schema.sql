\restrict pQZoXZ1t5gafhiSpciYCJh8oYOyVYJQ5Iogr0BsaA31FROdNu2X34saVp5bJ3kG

-- Dumped from database version 16.15 (Ubuntu 16.15-1.pgdg22.04+2)
-- Dumped by pg_dump version 17.11 (Debian 17.11-0+deb13u1)

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: timescaledb; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS timescaledb WITH SCHEMA public;


--
-- Name: EXTENSION timescaledb; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION timescaledb IS 'Enables scalable inserts and complex queries for time-series data (Community Edition)';


--
-- Name: timescaledb_toolkit; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS timescaledb_toolkit WITH SCHEMA public;


--
-- Name: EXTENSION timescaledb_toolkit; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION timescaledb_toolkit IS 'Library of analytical hyperfunctions, time-series pipelining, and other SQL utilities';


--
-- Name: address; Type: DOMAIN; Schema: public; Owner: -
--

CREATE DOMAIN public.address AS character(42);


--
-- Name: bytes16; Type: DOMAIN; Schema: public; Owner: -
--

CREATE DOMAIN public.bytes16 AS character(32);


--
-- Name: bytes32; Type: DOMAIN; Schema: public; Owner: -
--

CREATE DOMAIN public.bytes32 AS character(64);


--
-- Name: bytes64; Type: DOMAIN; Schema: public; Owner: -
--

CREATE DOMAIN public.bytes64 AS character(128);


--
-- Name: bytes8; Type: DOMAIN; Schema: public; Owner: -
--

CREATE DOMAIN public.bytes8 AS character(16);


--
-- Name: hash; Type: DOMAIN; Schema: public; Owner: -
--

CREATE DOMAIN public.hash AS character(66);


--
-- Name: hugeint; Type: DOMAIN; Schema: public; Owner: -
--

CREATE DOMAIN public.hugeint AS numeric(78,0);


--
-- Name: accounts_get_private_key_1(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.accounts_get_private_key_1() RETURNS public.bytes32
    LANGUAGE plpgsql
    AS $$
DECLARE
	selected_key BYTES64;
	random_offset INT;
	total_rows INT;
BEGIN
	SELECT COUNT(*) INTO total_rows FROM accounts_sender_keys_1;
	IF total_rows > 0 THEN
		random_offset := floor(random() * LEAST(5, total_rows))::INT;
		UPDATE accounts_sender_keys_1
		SET last_accessed = NOW()
		WHERE id = (
			SELECT id
			FROM accounts_sender_keys_1
			ORDER BY last_accessed ASC
			LIMIT 1
			OFFSET random_offset
		)
		RETURNING private_key INTO selected_key;
	END IF;
	RETURN selected_key;
END;
$$;


--
-- Name: accounts_get_private_key_2(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.accounts_get_private_key_2() RETURNS public.bytes32
    LANGUAGE plpgsql
    AS $$
DECLARE
	selected_key BYTES32;
BEGIN
	UPDATE accounts_sender_keys_1
	SET last_accessed = NOW()
	WHERE id = (
		SELECT id
		FROM accounts_sender_keys_1
		ORDER BY last_accessed ASC NULLS FIRST
		LIMIT 1
	)
	RETURNING private_key INTO selected_key;
	RETURN selected_key;
END;
$$;


--
-- Name: accounts_insert_nonce_1(public.address, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.accounts_insert_nonce_1(p_eoa_addr public.address, p_consumed_nonce integer) RETURNS integer
    LANGUAGE plpgsql
    AS $$
DECLARE
	v_secret_id INTEGER;
	v_nonce_id INTEGER;
BEGIN
	SELECT id INTO v_secret_id
	FROM accounts_secrets_1
	WHERE eoa_addr = p_eoa_addr;
	IF v_secret_id IS NULL THEN
		RAISE EXCEPTION 'address not found';
	END IF;
	INSERT INTO accounts_secrets_nonces_1 (secret_id, consumed_nonce)
	VALUES (v_secret_id, p_consumed_nonce)
	RETURNING id INTO v_nonce_id;
	RETURN v_nonce_id;
END;
$$;


--
-- Name: accounts_insert_nonce_2(public.address, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.accounts_insert_nonce_2(p_eoa_addr public.address, p_consumed_nonce integer) RETURNS integer
    LANGUAGE plpgsql
    AS $$
DECLARE
	v_secret_id INTEGER;
	v_nonce_id INTEGER;
BEGIN
	SELECT id INTO v_secret_id
	FROM accounts_secrets_1
	WHERE eoa_addr = p_eoa_addr AND valid_until > CURRENT_TIMESTAMP;
	IF v_secret_id IS NULL THEN
		RAISE EXCEPTION 'address not found';
	END IF;
	INSERT INTO accounts_secrets_nonces_1 (secret_id, consumed_nonce)
	VALUES (v_secret_id, p_consumed_nonce)
	RETURNING id INTO v_nonce_id;
	RETURN v_nonce_id;
END;
$$;


--
-- Name: accounts_insert_nonce_secret_1(public.address, public.bytes32, integer, public.bytes16); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.accounts_insert_nonce_secret_1(eoa_addr_ public.address, priv_key_ public.bytes32, nonce_ integer, salt_ public.bytes16) RETURNS void
    LANGUAGE plpgsql
    AS $$
BEGIN
	PERFORM accounts_insert_nonce_1(eoa_addr_, nonce_);
	INSERT INTO accounts_secrets_1(eoa_addr, priv_key, salt)
	VALUES (eoa_addr_, priv_key_, salt_);
END;
$$;


--
-- Name: accounts_insert_nonce_secret_2(public.address, public.bytes32, integer, public.bytes16); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.accounts_insert_nonce_secret_2(eoa_addr_ public.address, priv_key_ public.bytes32, nonce_ integer, salt_ public.bytes16) RETURNS void
    LANGUAGE plpgsql
    AS $$
BEGIN
	PERFORM accounts_insert_nonce_2(eoa_addr_, nonce_);
	INSERT INTO accounts_secrets_1(eoa_addr, priv_key, salt)
	VALUES (eoa_addr_, priv_key_, salt_);
END;
$$;


--
-- Name: accounts_insert_nonce_secret_3(public.address, public.bytes32, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.accounts_insert_nonce_secret_3(eoa_addr_ public.address, secret_ public.bytes32, nonce_ integer) RETURNS void
    LANGUAGE plpgsql
    AS $$
BEGIN
	INSERT INTO accounts_secrets_nonces_2(eoa_addr, nonce) VALUES (eoa_addr_, nonce_);
	INSERT INTO accounts_secrets_2(eoa_addr, secret)
	VALUES (eoa_addr_, secret_);
END;
$$;


--
-- Name: florin_insert_question_1(character varying, character varying); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.florin_insert_question_1(p_ip character varying, p_question character varying) RETURNS integer
    LANGUAGE sql
    AS $$
	INSERT INTO florin_questions_and_answers_question_1 (ip, question)
	SELECT p_ip, p_question
	WHERE NOT EXISTS (
		SELECT 1
		FROM florin_questions_and_answers_question_1
		WHERE ip = p_ip
			AND created_by > CURRENT_TIMESTAMP - INTERVAL '1 minute'
	)
	RETURNING id;
$$;


--
-- Name: florin_support_transactions_details_1(text, text, text, text, integer, integer, integer, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.florin_support_transactions_details_1(p_address text, p_emitter_addr text DEFAULT NULL::text, p_block_hash text DEFAULT NULL::text, p_transaction_hash text DEFAULT NULL::text, p_from_block integer DEFAULT NULL::integer, p_to_block integer DEFAULT NULL::integer, p_limit integer DEFAULT 100, p_offset integer DEFAULT 0) RETURNS TABLE(transaction_hash text, block_hash text, block_number integer, events jsonb)
    LANGUAGE sql STABLE
    AS $$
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


--
-- Name: liquidator_bot_liquidate_1(public.hugeint[], public.hash); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.liquidator_bot_liquidate_1(p_trove_ids public.hugeint[], p_transaction_hash public.hash) RETURNS void
    LANGUAGE sql
    AS $$
	INSERT INTO liquidator_bot_liquidation_1 (
		trove_id,
		transaction_hash
	)
	SELECT trove_id, p_transaction_hash
	FROM unnest(p_trove_ids) AS ids(trove_id)
	ON CONFLICT (transaction_hash, trove_id) DO NOTHING;
$$;


--
-- Name: swagyolo(public.hash, bigint); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.swagyolo(p_hash public.hash, p_timestamp bigint) RETURNS void
    LANGUAGE sql
    AS $$
	SELECT swagyolo(p_hash, to_timestamp(p_timestamp::double precision) AT TIME ZONE 'UTC');
$$;


--
-- Name: swagyolo(public.hash, timestamp without time zone); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.swagyolo(p_hash public.hash, p_timestamp timestamp without time zone) RETURNS void
    LANGUAGE plpgsql
    AS $$
BEGIN
	IF p_hash IS NULL OR p_timestamp IS NULL THEN
		RAISE EXCEPTION 'hash and timestamp must not be NULL';
	END IF;

	UPDATE liquity_events_active_pool_address_added SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_active_pool_address_changed SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_active_pool_bold_debt_updated SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_active_pool_coll_balance_updated SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_add_manager_updated SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_b_updated SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_base_rate_updated SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_batch_updated SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_batched_trove_updated SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_bold_token_address_changed SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_bold_token_approval SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_bold_token_transfer SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_borrower_operations_address_added SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_borrower_operations_address_changed SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_coll_balance_updated SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_coll_sent SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_coll_surplus_pool_address_changed SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_coll_token_address_changed SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_collateral_registry_address_changed SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_default_pool_address_changed SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_default_pool_bold_debt_updated SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_default_pool_coll_balance_updated SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_deposit_operation SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_deposit_updated SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_gas_pool_address_changed SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_hint_helpers_address_changed SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_interest_router_address_changed SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_last_good_price_updated SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_last_fee_op_time_updated SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_liquidation SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_metadata_nft_address_changed SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_multi_trove_getter_address_changed SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_ownership_transferred SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_p_updated SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_price_feed_address_changed SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_redemption SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_redemption_fee_paid_to_trove SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_remove_manager_and_receiver_updated SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_s_updated SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_scale_updated SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_shut_down_from_oracle_failure SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_sorted_troves_address_changed SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_stability_pool_address_added SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_stability_pool_address_changed SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_stability_pool_bold_balance_updated SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_stability_pool_coll_balance_updated SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_trove_manager_address_added SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_trove_manager_address_changed SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_trove_nft_address_changed SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_trove_nft_approval SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_trove_nft_approval_for_all SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_trove_nft_transfer SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_trove_operation SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_trove_updated SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_weth_address_changed SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_operation_queued SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_operation_executed SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_operation_cancelled SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_storage_wiped SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE liquity_events_upgraded SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE yearn_events_deposit SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE yearn_events_withdraw SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE yearn_events_transfer SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE yearn_events_approval SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE yearn_events_strategy_changed SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE yearn_events_strategy_reported SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE yearn_events_debt_updated SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE yearn_events_role_set SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE yearn_events_update_future_role_manager SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE yearn_events_update_role_manager SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE yearn_events_update_accountant SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE yearn_events_update_deposit_hook SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE yearn_events_update_withdraw_hook SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE yearn_events_update_transfer_hook SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE yearn_events_update_default_queue SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE yearn_events_update_use_default_queue SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE yearn_events_update_auto_allocate SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE yearn_events_update_paused SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE yearn_events_updated_max_debt_for_strategy SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE yearn_events_update_deposit_limit SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE yearn_events_update_minimum_total_idle SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE yearn_events_update_profit_max_unlock_time SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE yearn_events_debt_purchased SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE yearn_events_shutdown SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE yearn_events_new_vault SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE yearn_events_update_protocol_fee_bps SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE yearn_events_update_protocol_fee_recipient SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE yearn_events_update_custom_protocol_fee SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE yearn_events_removed_custom_protocol_fee SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE yearn_events_factory_shutdown SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE yearn_events_governance_transferred SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
	UPDATE yearn_events_update_pending_governance SET block_timestamp = p_timestamp WHERE block_hash = p_hash;
END;
$$;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: accounts_executed_transactions_1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.accounts_executed_transactions_1 (
    id integer NOT NULL,
    eoa_addr public.address NOT NULL,
    transaction_hash public.hash NOT NULL
);


--
-- Name: accounts_executed_transactions_1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.accounts_executed_transactions_1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: accounts_executed_transactions_1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.accounts_executed_transactions_1_id_seq OWNED BY public.accounts_executed_transactions_1.id;


--
-- Name: accounts_executed_transactions_2; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.accounts_executed_transactions_2 (
    id integer NOT NULL,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    eoa_addr public.address NOT NULL,
    transaction_hash public.hash NOT NULL,
    gas_limit integer NOT NULL,
    desc_ character varying NOT NULL
);


--
-- Name: accounts_executed_transactions_2_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.accounts_executed_transactions_2_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: accounts_executed_transactions_2_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.accounts_executed_transactions_2_id_seq OWNED BY public.accounts_executed_transactions_2.id;


--
-- Name: accounts_migrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.accounts_migrations (
    version character varying(255) NOT NULL
);


--
-- Name: accounts_secrets_1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.accounts_secrets_1 (
    id integer NOT NULL,
    eoa_addr public.address NOT NULL,
    priv_key public.bytes32 NOT NULL,
    salt public.bytes16 NOT NULL,
    valid_until timestamp without time zone DEFAULT (CURRENT_TIMESTAMP + '1 mon'::interval) NOT NULL
);


--
-- Name: accounts_secrets_1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.accounts_secrets_1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: accounts_secrets_1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.accounts_secrets_1_id_seq OWNED BY public.accounts_secrets_1.id;


--
-- Name: accounts_secrets_2; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.accounts_secrets_2 (
    id integer NOT NULL,
    eoa_addr public.address NOT NULL,
    secret public.bytes32,
    valid_until timestamp without time zone DEFAULT (CURRENT_TIMESTAMP + '1 mon'::interval) NOT NULL
);


--
-- Name: accounts_secrets_2_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.accounts_secrets_2_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: accounts_secrets_2_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.accounts_secrets_2_id_seq OWNED BY public.accounts_secrets_2.id;


--
-- Name: accounts_secrets_nonces_1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.accounts_secrets_nonces_1 (
    id integer NOT NULL,
    secret_id integer NOT NULL,
    consumed_nonce integer NOT NULL
);


--
-- Name: accounts_secrets_nonces_1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.accounts_secrets_nonces_1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: accounts_secrets_nonces_1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.accounts_secrets_nonces_1_id_seq OWNED BY public.accounts_secrets_nonces_1.id;


--
-- Name: accounts_secrets_nonces_2; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.accounts_secrets_nonces_2 (
    id integer NOT NULL,
    eoa_addr public.address NOT NULL,
    nonce integer NOT NULL
);


--
-- Name: accounts_secrets_nonces_2_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.accounts_secrets_nonces_2_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: accounts_secrets_nonces_2_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.accounts_secrets_nonces_2_id_seq OWNED BY public.accounts_secrets_nonces_2.id;


--
-- Name: accounts_sender_keys_1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.accounts_sender_keys_1 (
    id integer NOT NULL,
    private_key public.bytes32 NOT NULL,
    last_accessed timestamp without time zone
);


--
-- Name: accounts_sender_keys_1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.accounts_sender_keys_1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: accounts_sender_keys_1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.accounts_sender_keys_1_id_seq OWNED BY public.accounts_sender_keys_1.id;


--
-- Name: accounts_transaction_statistics_1; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.accounts_transaction_statistics_1 AS
 SELECT desc_ AS action,
    avg(
        CASE
            WHEN (created_at >= (now() - '24:00:00'::interval)) THEN gas_limit
            ELSE NULL::integer
        END) AS avg_gas_limit_24_hours,
    avg(
        CASE
            WHEN (created_at >= (now() - '7 days'::interval)) THEN gas_limit
            ELSE NULL::integer
        END) AS avg_gas_limit_week,
    avg(gas_limit) AS avg_gas_limit_all_time,
    (count(
        CASE
            WHEN (created_at >= (now() - '24:00:00'::interval)) THEN 1
            ELSE NULL::integer
        END))::integer AS tx_24_hours,
    (count(
        CASE
            WHEN (created_at >= (now() - '7 days'::interval)) THEN 1
            ELSE NULL::integer
        END))::integer AS tx_week,
    (count(*))::integer AS tx_all_time
   FROM public.accounts_executed_transactions_2
  GROUP BY desc_;


--
-- Name: florin_apr_recorded_1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.florin_apr_recorded_1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    stability_pool public.address NOT NULL,
    active_pool public.address NOT NULL,
    apr numeric NOT NULL
);


--
-- Name: florin_apr_recorded_1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.florin_apr_recorded_1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: florin_apr_recorded_1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.florin_apr_recorded_1_id_seq OWNED BY public.florin_apr_recorded_1.id;


--
-- Name: liquity_events_active_pool_coll_balance_updated; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_active_pool_coll_balance_updated (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    coll_balance public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_default_pool_coll_balance_updated; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_default_pool_coll_balance_updated (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    coll_balance public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: florin_collateral_deposited_1; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.florin_collateral_deposited_1 AS
 WITH latest_active_pool AS (
         SELECT DISTINCT ON (liquity_events_active_pool_coll_balance_updated.emitter_addr) liquity_events_active_pool_coll_balance_updated.emitter_addr,
            liquity_events_active_pool_coll_balance_updated.coll_balance
           FROM public.liquity_events_active_pool_coll_balance_updated
          ORDER BY liquity_events_active_pool_coll_balance_updated.emitter_addr, liquity_events_active_pool_coll_balance_updated.block_number DESC, liquity_events_active_pool_coll_balance_updated.id DESC
        ), latest_default_pool AS (
         SELECT DISTINCT ON (liquity_events_default_pool_coll_balance_updated.emitter_addr) liquity_events_default_pool_coll_balance_updated.emitter_addr,
            liquity_events_default_pool_coll_balance_updated.coll_balance
           FROM public.liquity_events_default_pool_coll_balance_updated
          ORDER BY liquity_events_default_pool_coll_balance_updated.emitter_addr, liquity_events_default_pool_coll_balance_updated.block_number DESC, liquity_events_default_pool_coll_balance_updated.id DESC
        )
 SELECT (COALESCE(( SELECT sum((latest_active_pool.coll_balance)::numeric) AS sum
           FROM latest_active_pool), (0)::numeric) + COALESCE(( SELECT sum((latest_default_pool.coll_balance)::numeric) AS sum
           FROM latest_default_pool), (0)::numeric)) AS amount;


--
-- Name: florin_faucet_amounts_sent_1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.florin_faucet_amounts_sent_1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    recipient public.address NOT NULL,
    x_handle character varying
);


--
-- Name: florin_faucet_amounts_sent_1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.florin_faucet_amounts_sent_1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: florin_faucet_amounts_sent_1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.florin_faucet_amounts_sent_1_id_seq OWNED BY public.florin_faucet_amounts_sent_1.id;


--
-- Name: florin_faucet_migrationst; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.florin_faucet_migrationst (
    version character varying(255) NOT NULL
);


--
-- Name: liquity_events_bold_token_address_changed; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_bold_token_address_changed (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    new_bold_token_address public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_bold_token_transfer; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_bold_token_transfer (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    from_address public.address NOT NULL,
    to_address public.address NOT NULL,
    value public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: florin_fusd_outstanding_1; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.florin_fusd_outstanding_1 AS
 SELECT COALESCE(sum(
        CASE
            WHEN ((from_address)::bpchar = '0x0000000000000000000000000000000000000000'::bpchar) THEN (value)::numeric
            WHEN ((to_address)::bpchar = '0x0000000000000000000000000000000000000000'::bpchar) THEN (- (value)::numeric)
            ELSE (0)::numeric
        END), (0)::numeric) AS amount
   FROM public.liquity_events_bold_token_transfer
  WHERE ((emitter_addr)::bpchar IN ( SELECT DISTINCT liquity_events_bold_token_address_changed.new_bold_token_address
           FROM public.liquity_events_bold_token_address_changed));


--
-- Name: florin_ingestor_checkpointing_1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.florin_ingestor_checkpointing_1 (
    id integer NOT NULL,
    last_updated timestamp without time zone NOT NULL,
    block_number integer NOT NULL
);


--
-- Name: florin_ingestor_checkpointing_1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.florin_ingestor_checkpointing_1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: florin_ingestor_checkpointing_1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.florin_ingestor_checkpointing_1_id_seq OWNED BY public.florin_ingestor_checkpointing_1.id;


--
-- Name: florin_ingestor_checkpointing_1_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.florin_ingestor_checkpointing_1_testnet_v1 (
    id integer NOT NULL,
    last_updated timestamp without time zone NOT NULL,
    block_number integer NOT NULL
);


--
-- Name: florin_ingestor_checkpointing_1_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.florin_ingestor_checkpointing_1_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: florin_ingestor_checkpointing_1_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.florin_ingestor_checkpointing_1_testnet_v1_id_seq OWNED BY public.florin_ingestor_checkpointing_1_testnet_v1.id;


--
-- Name: florin_migrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.florin_migrations (
    version character varying(255) NOT NULL
);


--
-- Name: liquity_events_batch_updated; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_batch_updated (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    interest_batch_manager public.address NOT NULL,
    operation integer NOT NULL,
    debt public.hugeint NOT NULL,
    coll public.hugeint NOT NULL,
    annual_interest_rate public.hugeint NOT NULL,
    annual_management_fee public.hugeint NOT NULL,
    total_debt_shares public.hugeint NOT NULL,
    debt_increase_from_upfront_fee public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_batched_trove_updated; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_batched_trove_updated (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    trove_id public.hugeint NOT NULL,
    interest_batch_manager public.address NOT NULL,
    batch_debt_shares public.hugeint NOT NULL,
    coll public.hugeint NOT NULL,
    stake public.hugeint NOT NULL,
    snapshot_of_total_coll_redist public.hugeint NOT NULL,
    snapshot_of_total_debt_redist public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_trove_nft_address_changed; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_trove_nft_address_changed (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    new_trove_nft_address public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_trove_nft_transfer; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_trove_nft_transfer (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    from_address public.address NOT NULL,
    to_address public.address NOT NULL,
    token_id public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_trove_operation; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_trove_operation (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    trove_id public.hugeint NOT NULL,
    operation integer NOT NULL,
    annual_interest_rate public.hugeint NOT NULL,
    debt_increase_from_redist public.hugeint NOT NULL,
    debt_increase_from_upfront_fee public.hugeint NOT NULL,
    debt_change_from_operation public.hugeint NOT NULL,
    coll_increase_from_redist public.hugeint NOT NULL,
    coll_change_from_operation public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_trove_updated; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_trove_updated (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    trove_id public.hugeint NOT NULL,
    debt public.hugeint NOT NULL,
    coll public.hugeint NOT NULL,
    stake public.hugeint NOT NULL,
    annual_interest_rate public.hugeint NOT NULL,
    snapshot_of_total_coll_redist public.hugeint NOT NULL,
    snapshot_of_total_debt_redist public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: florin_outstanding_positions_1; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.florin_outstanding_positions_1 AS
 WITH latest_operation AS (
         SELECT DISTINCT ON (liquity_events_trove_operation.emitter_addr, liquity_events_trove_operation.trove_id) liquity_events_trove_operation.id,
            liquity_events_trove_operation.block_hash,
            liquity_events_trove_operation.transaction_hash,
            liquity_events_trove_operation.block_number,
            liquity_events_trove_operation.emitter_addr,
            liquity_events_trove_operation.trove_id,
            liquity_events_trove_operation.operation,
            liquity_events_trove_operation.annual_interest_rate
           FROM public.liquity_events_trove_operation
          ORDER BY liquity_events_trove_operation.emitter_addr, liquity_events_trove_operation.trove_id, liquity_events_trove_operation.block_number DESC, liquity_events_trove_operation.id DESC
        ), latest_mode_change AS (
         SELECT DISTINCT ON (liquity_events_trove_operation.emitter_addr, liquity_events_trove_operation.trove_id) liquity_events_trove_operation.emitter_addr,
            liquity_events_trove_operation.trove_id,
            liquity_events_trove_operation.operation
           FROM public.liquity_events_trove_operation
          WHERE (liquity_events_trove_operation.operation = ANY (ARRAY[0, 1, 5, 7, 8, 9]))
          ORDER BY liquity_events_trove_operation.emitter_addr, liquity_events_trove_operation.trove_id, liquity_events_trove_operation.block_number DESC, liquity_events_trove_operation.id DESC
        ), latest_batch AS (
         SELECT DISTINCT ON (liquity_events_batch_updated.emitter_addr, liquity_events_batch_updated.interest_batch_manager) liquity_events_batch_updated.emitter_addr,
            liquity_events_batch_updated.interest_batch_manager,
            liquity_events_batch_updated.debt,
            liquity_events_batch_updated.annual_interest_rate,
            liquity_events_batch_updated.total_debt_shares
           FROM public.liquity_events_batch_updated
          ORDER BY liquity_events_batch_updated.emitter_addr, liquity_events_batch_updated.interest_batch_manager, liquity_events_batch_updated.block_number DESC, liquity_events_batch_updated.id DESC
        ), latest_batched_trove AS (
         SELECT DISTINCT ON (liquity_events_batched_trove_updated.emitter_addr, liquity_events_batched_trove_updated.trove_id) liquity_events_batched_trove_updated.emitter_addr,
            liquity_events_batched_trove_updated.trove_id,
            liquity_events_batched_trove_updated.interest_batch_manager,
            liquity_events_batched_trove_updated.batch_debt_shares
           FROM public.liquity_events_batched_trove_updated
          ORDER BY liquity_events_batched_trove_updated.emitter_addr, liquity_events_batched_trove_updated.trove_id, liquity_events_batched_trove_updated.block_number DESC, liquity_events_batched_trove_updated.id DESC
        ), latest_trove_nft AS (
         SELECT DISTINCT ON (liquity_events_trove_nft_address_changed.emitter_addr) liquity_events_trove_nft_address_changed.emitter_addr AS trove_manager,
            liquity_events_trove_nft_address_changed.new_trove_nft_address AS trove_nft
           FROM public.liquity_events_trove_nft_address_changed
          ORDER BY liquity_events_trove_nft_address_changed.emitter_addr, liquity_events_trove_nft_address_changed.block_number DESC, liquity_events_trove_nft_address_changed.id DESC
        ), latest_owner AS (
         SELECT DISTINCT ON (liquity_events_trove_nft_transfer.emitter_addr, liquity_events_trove_nft_transfer.token_id) liquity_events_trove_nft_transfer.emitter_addr AS trove_nft,
            liquity_events_trove_nft_transfer.token_id,
            liquity_events_trove_nft_transfer.to_address AS owner
           FROM public.liquity_events_trove_nft_transfer
          ORDER BY liquity_events_trove_nft_transfer.emitter_addr, liquity_events_trove_nft_transfer.token_id, liquity_events_trove_nft_transfer.block_number DESC, liquity_events_trove_nft_transfer.id DESC
        ), positions AS (
         SELECT o.block_hash,
            o.transaction_hash,
            o.block_number,
            o.emitter_addr AS trove_manager,
            o.trove_id,
            owner.owner,
                CASE
                    WHEN ((mode.operation = ANY (ARRAY[7, 8])) AND (b.trove_id IS NOT NULL)) THEN trunc((((batch.debt)::numeric * (b.batch_debt_shares)::numeric) / NULLIF((batch.total_debt_shares)::numeric, (0)::numeric)))
                    ELSE (t.debt)::numeric
                END AS debt,
            COALESCE(t.coll, b.coll) AS coll,
            COALESCE(t.stake, b.stake) AS stake,
                CASE
                    WHEN (mode.operation = ANY (ARRAY[7, 8])) THEN batch.annual_interest_rate
                    ELSE COALESCE(t.annual_interest_rate, o.annual_interest_rate)
                END AS annual_interest_rate,
            COALESCE(t.snapshot_of_total_coll_redist, b.snapshot_of_total_coll_redist) AS snapshot_of_total_coll_redist,
            COALESCE(t.snapshot_of_total_debt_redist, b.snapshot_of_total_debt_redist) AS snapshot_of_total_debt_redist,
                CASE
                    WHEN (mode.operation = ANY (ARRAY[7, 8])) THEN (batched.interest_batch_manager)::bpchar
                    ELSE NULL::bpchar
                END AS interest_batch_manager
           FROM (((((((latest_operation o
             JOIN latest_mode_change mode ON ((((mode.emitter_addr)::bpchar = (o.emitter_addr)::bpchar) AND ((mode.trove_id)::numeric = (o.trove_id)::numeric))))
             LEFT JOIN public.liquity_events_trove_updated t ON ((((t.emitter_addr)::bpchar = (o.emitter_addr)::bpchar) AND ((t.trove_id)::numeric = (o.trove_id)::numeric) AND ((t.transaction_hash)::bpchar = (o.transaction_hash)::bpchar))))
             LEFT JOIN public.liquity_events_batched_trove_updated b ON ((((b.emitter_addr)::bpchar = (o.emitter_addr)::bpchar) AND ((b.trove_id)::numeric = (o.trove_id)::numeric) AND ((b.transaction_hash)::bpchar = (o.transaction_hash)::bpchar))))
             LEFT JOIN latest_batched_trove batched ON ((((batched.emitter_addr)::bpchar = (o.emitter_addr)::bpchar) AND ((batched.trove_id)::numeric = (o.trove_id)::numeric))))
             LEFT JOIN latest_batch batch ON ((((batch.emitter_addr)::bpchar = (batched.emitter_addr)::bpchar) AND ((batch.interest_batch_manager)::bpchar = (batched.interest_batch_manager)::bpchar))))
             LEFT JOIN latest_trove_nft nft ON (((nft.trove_manager)::bpchar = (o.emitter_addr)::bpchar)))
             LEFT JOIN latest_owner owner ON ((((owner.trove_nft)::bpchar = (nft.trove_nft)::bpchar) AND ((owner.token_id)::numeric = (o.trove_id)::numeric))))
          WHERE (o.operation <> ALL (ARRAY[1, 5]))
        )
 SELECT block_hash,
    transaction_hash,
    block_number,
    trove_manager,
    trove_id,
    owner,
    debt,
    coll,
    stake,
    annual_interest_rate,
    snapshot_of_total_coll_redist,
    snapshot_of_total_debt_redist,
    interest_batch_manager
   FROM positions
  WHERE ((debt > (0)::numeric) AND ((coll)::numeric > (0)::numeric));


--
-- Name: florin_outstanding_positions_2; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.florin_outstanding_positions_2 AS
 WITH latest_operation AS (
         SELECT DISTINCT ON (liquity_events_trove_operation.emitter_addr, liquity_events_trove_operation.trove_id) liquity_events_trove_operation.id,
            liquity_events_trove_operation.block_hash,
            liquity_events_trove_operation.transaction_hash,
            liquity_events_trove_operation.block_number,
            liquity_events_trove_operation.block_timestamp,
            liquity_events_trove_operation.emitter_addr,
            liquity_events_trove_operation.trove_id,
            liquity_events_trove_operation.operation,
            liquity_events_trove_operation.annual_interest_rate
           FROM public.liquity_events_trove_operation
          ORDER BY liquity_events_trove_operation.emitter_addr, liquity_events_trove_operation.trove_id, liquity_events_trove_operation.block_number DESC, liquity_events_trove_operation.id DESC
        ), latest_mode_change AS (
         SELECT DISTINCT ON (liquity_events_trove_operation.emitter_addr, liquity_events_trove_operation.trove_id) liquity_events_trove_operation.emitter_addr,
            liquity_events_trove_operation.trove_id,
            liquity_events_trove_operation.operation
           FROM public.liquity_events_trove_operation
          WHERE (liquity_events_trove_operation.operation = ANY (ARRAY[0, 1, 5, 7, 8, 9]))
          ORDER BY liquity_events_trove_operation.emitter_addr, liquity_events_trove_operation.trove_id, liquity_events_trove_operation.block_number DESC, liquity_events_trove_operation.id DESC
        ), latest_batch AS (
         SELECT DISTINCT ON (liquity_events_batch_updated.emitter_addr, liquity_events_batch_updated.interest_batch_manager) liquity_events_batch_updated.emitter_addr,
            liquity_events_batch_updated.interest_batch_manager,
            liquity_events_batch_updated.debt,
            liquity_events_batch_updated.annual_interest_rate,
            liquity_events_batch_updated.total_debt_shares,
            liquity_events_batch_updated.block_number,
            liquity_events_batch_updated.block_timestamp
           FROM public.liquity_events_batch_updated
          ORDER BY liquity_events_batch_updated.emitter_addr, liquity_events_batch_updated.interest_batch_manager, liquity_events_batch_updated.block_number DESC, liquity_events_batch_updated.id DESC
        ), latest_batched_trove AS (
         SELECT DISTINCT ON (liquity_events_batched_trove_updated.emitter_addr, liquity_events_batched_trove_updated.trove_id) liquity_events_batched_trove_updated.emitter_addr,
            liquity_events_batched_trove_updated.trove_id,
            liquity_events_batched_trove_updated.interest_batch_manager,
            liquity_events_batched_trove_updated.batch_debt_shares
           FROM public.liquity_events_batched_trove_updated
          ORDER BY liquity_events_batched_trove_updated.emitter_addr, liquity_events_batched_trove_updated.trove_id, liquity_events_batched_trove_updated.block_number DESC, liquity_events_batched_trove_updated.id DESC
        ), latest_trove_nft AS (
         SELECT DISTINCT ON (liquity_events_trove_nft_address_changed.emitter_addr) liquity_events_trove_nft_address_changed.emitter_addr AS trove_manager,
            liquity_events_trove_nft_address_changed.new_trove_nft_address AS trove_nft
           FROM public.liquity_events_trove_nft_address_changed
          ORDER BY liquity_events_trove_nft_address_changed.emitter_addr, liquity_events_trove_nft_address_changed.block_number DESC, liquity_events_trove_nft_address_changed.id DESC
        ), latest_owner AS (
         SELECT DISTINCT ON (liquity_events_trove_nft_transfer.emitter_addr, liquity_events_trove_nft_transfer.token_id) liquity_events_trove_nft_transfer.emitter_addr AS trove_nft,
            liquity_events_trove_nft_transfer.token_id,
            liquity_events_trove_nft_transfer.to_address AS owner
           FROM public.liquity_events_trove_nft_transfer
          ORDER BY liquity_events_trove_nft_transfer.emitter_addr, liquity_events_trove_nft_transfer.token_id, liquity_events_trove_nft_transfer.block_number DESC, liquity_events_trove_nft_transfer.id DESC
        ), positions AS (
         SELECT o.block_hash,
            o.transaction_hash,
            o.block_number,
            o.emitter_addr AS trove_manager,
            o.trove_id,
            owner.owner,
                CASE
                    WHEN ((mode.operation = ANY (ARRAY[7, 8])) AND (b.trove_id IS NOT NULL)) THEN trunc((((batch.debt)::numeric * (b.batch_debt_shares)::numeric) / NULLIF((batch.total_debt_shares)::numeric, (0)::numeric)))
                    ELSE (t.debt)::numeric
                END AS debt,
            COALESCE(t.coll, b.coll) AS coll,
            COALESCE(t.stake, b.stake) AS stake,
                CASE
                    WHEN (mode.operation = ANY (ARRAY[7, 8])) THEN batch.annual_interest_rate
                    ELSE COALESCE(t.annual_interest_rate, o.annual_interest_rate)
                END AS annual_interest_rate,
            COALESCE(t.snapshot_of_total_coll_redist, b.snapshot_of_total_coll_redist) AS snapshot_of_total_coll_redist,
            COALESCE(t.snapshot_of_total_debt_redist, b.snapshot_of_total_debt_redist) AS snapshot_of_total_debt_redist,
                CASE
                    WHEN (mode.operation = ANY (ARRAY[7, 8])) THEN (batched.interest_batch_manager)::bpchar
                    ELSE NULL::bpchar
                END AS interest_batch_manager,
                CASE
                    WHEN ((mode.operation = ANY (ARRAY[7, 8])) AND (batch.block_number > o.block_number)) THEN batch.block_timestamp
                    ELSE o.block_timestamp
                END AS updated_at,
            o.block_timestamp
           FROM (((((((latest_operation o
             JOIN latest_mode_change mode ON ((((mode.emitter_addr)::bpchar = (o.emitter_addr)::bpchar) AND ((mode.trove_id)::numeric = (o.trove_id)::numeric))))
             LEFT JOIN public.liquity_events_trove_updated t ON ((((t.emitter_addr)::bpchar = (o.emitter_addr)::bpchar) AND ((t.trove_id)::numeric = (o.trove_id)::numeric) AND ((t.transaction_hash)::bpchar = (o.transaction_hash)::bpchar))))
             LEFT JOIN public.liquity_events_batched_trove_updated b ON ((((b.emitter_addr)::bpchar = (o.emitter_addr)::bpchar) AND ((b.trove_id)::numeric = (o.trove_id)::numeric) AND ((b.transaction_hash)::bpchar = (o.transaction_hash)::bpchar))))
             LEFT JOIN latest_batched_trove batched ON ((((batched.emitter_addr)::bpchar = (o.emitter_addr)::bpchar) AND ((batched.trove_id)::numeric = (o.trove_id)::numeric))))
             LEFT JOIN latest_batch batch ON ((((batch.emitter_addr)::bpchar = (batched.emitter_addr)::bpchar) AND ((batch.interest_batch_manager)::bpchar = (batched.interest_batch_manager)::bpchar))))
             LEFT JOIN latest_trove_nft nft ON (((nft.trove_manager)::bpchar = (o.emitter_addr)::bpchar)))
             LEFT JOIN latest_owner owner ON ((((owner.trove_nft)::bpchar = (nft.trove_nft)::bpchar) AND ((owner.token_id)::numeric = (o.trove_id)::numeric))))
          WHERE (o.operation <> ALL (ARRAY[1, 5]))
        )
 SELECT block_hash,
    transaction_hash,
    block_number,
    trove_manager,
    trove_id,
    owner,
    debt,
    coll,
    stake,
    annual_interest_rate,
    snapshot_of_total_coll_redist,
    snapshot_of_total_debt_redist,
    interest_batch_manager,
    updated_at,
    block_timestamp
   FROM positions
  WHERE ((debt > (0)::numeric) AND ((coll)::numeric > (0)::numeric));


--
-- Name: florin_questions_and_answers_question_1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.florin_questions_and_answers_question_1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    ip character varying NOT NULL,
    question character varying NOT NULL
);


--
-- Name: florin_questions_and_answers_question_1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.florin_questions_and_answers_question_1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: florin_questions_and_answers_question_1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.florin_questions_and_answers_question_1_id_seq OWNED BY public.florin_questions_and_answers_question_1.id;


--
-- Name: liquity_events_stability_pool_bold_balance_updated; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_stability_pool_bold_balance_updated (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    new_balance public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: florin_stability_pool_1; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.florin_stability_pool_1 AS
 WITH latest_stability_pool AS (
         SELECT DISTINCT ON (liquity_events_stability_pool_bold_balance_updated.emitter_addr) liquity_events_stability_pool_bold_balance_updated.emitter_addr,
            liquity_events_stability_pool_bold_balance_updated.new_balance
           FROM public.liquity_events_stability_pool_bold_balance_updated
          ORDER BY liquity_events_stability_pool_bold_balance_updated.emitter_addr, liquity_events_stability_pool_bold_balance_updated.block_number DESC, liquity_events_stability_pool_bold_balance_updated.id DESC
        )
 SELECT COALESCE(sum((new_balance)::numeric), (0)::numeric) AS amount
   FROM latest_stability_pool;


--
-- Name: liquity_events_active_pool_address_added; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_active_pool_address_added (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    new_active_pool_address public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_active_pool_address_changed; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_active_pool_address_changed (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    new_active_pool_address public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_active_pool_bold_debt_updated; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_active_pool_bold_debt_updated (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    recorded_debt_sum public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_add_manager_updated; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_add_manager_updated (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    trove_id public.hugeint NOT NULL,
    new_add_manager public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_b_updated; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_b_updated (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    b public.hugeint NOT NULL,
    scale public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_base_rate_updated; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_base_rate_updated (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    base_rate public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_bold_token_approval; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_bold_token_approval (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    owner public.address NOT NULL,
    spender public.address NOT NULL,
    value public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_borrower_operations_address_added; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_borrower_operations_address_added (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    new_borrower_operations_address public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_borrower_operations_address_changed; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_borrower_operations_address_changed (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    new_borrower_operations_address public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_coll_balance_updated; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_coll_balance_updated (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    account public.address NOT NULL,
    new_balance public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_coll_sent; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_coll_sent (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    to_address public.address NOT NULL,
    amount public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_coll_surplus_pool_address_changed; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_coll_surplus_pool_address_changed (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    coll_surplus_pool_address public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_coll_token_address_changed; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_coll_token_address_changed (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    new_coll_token_address public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_collateral_registry_address_changed; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_collateral_registry_address_changed (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    collateral_registry_address public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_default_pool_address_changed; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_default_pool_address_changed (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    new_default_pool_address public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_default_pool_bold_debt_updated; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_default_pool_bold_debt_updated (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    bold_debt public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_deposit_operation; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_deposit_operation (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    depositor public.address NOT NULL,
    operation integer NOT NULL,
    deposit_loss_since_last_operation public.hugeint NOT NULL,
    top_up_or_withdrawal public.hugeint NOT NULL,
    yield_gain_since_last_operation public.hugeint NOT NULL,
    yield_gain_claimed public.hugeint NOT NULL,
    eth_gain_since_last_operation public.hugeint NOT NULL,
    eth_gain_claimed public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_deposit_updated; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_deposit_updated (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    depositor public.address NOT NULL,
    new_deposit public.hugeint NOT NULL,
    stashed_coll public.hugeint NOT NULL,
    snapshot_p public.hugeint NOT NULL,
    snapshot_s public.hugeint NOT NULL,
    snapshot_b public.hugeint NOT NULL,
    snapshot_scale public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_gas_pool_address_changed; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_gas_pool_address_changed (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    gas_pool_address public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_hint_helpers_address_changed; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_hint_helpers_address_changed (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    hint_helpers_address public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_interest_router_address_changed; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_interest_router_address_changed (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    interest_router_address public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_last_fee_op_time_updated; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_last_fee_op_time_updated (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    last_fee_op_time public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_last_good_price_updated; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_last_good_price_updated (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    last_good_price public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_liquidation; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_liquidation (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    debt_offset_by_sp public.hugeint NOT NULL,
    debt_redistributed public.hugeint NOT NULL,
    bold_gas_compensation public.hugeint NOT NULL,
    coll_gas_compensation public.hugeint NOT NULL,
    coll_sent_to_sp public.hugeint NOT NULL,
    coll_redistributed public.hugeint NOT NULL,
    coll_surplus public.hugeint NOT NULL,
    l_eth public.hugeint NOT NULL,
    l_bold_debt public.hugeint NOT NULL,
    price public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_metadata_nft_address_changed; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_metadata_nft_address_changed (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    metadata_nft_address public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_multi_trove_getter_address_changed; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_multi_trove_getter_address_changed (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    multi_trove_getter_address public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_operation_cancelled; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_operation_cancelled (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    digest public.hash NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_operation_executed; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_operation_executed (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    digest public.hash NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_operation_queued; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_operation_queued (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    digest public.hash NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_ownership_transferred; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_ownership_transferred (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    previous_owner public.address NOT NULL,
    new_owner public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_p_updated; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_p_updated (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    p public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_price_feed_address_changed; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_price_feed_address_changed (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    new_price_feed_address public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_redemption; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_redemption (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    attempted_bold_amount public.hugeint NOT NULL,
    actual_bold_amount public.hugeint NOT NULL,
    eth_sent public.hugeint NOT NULL,
    eth_fee public.hugeint NOT NULL,
    price public.hugeint NOT NULL,
    redemption_price public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_redemption_fee_paid_to_trove; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_redemption_fee_paid_to_trove (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    trove_id public.hugeint NOT NULL,
    eth_fee public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_remove_manager_and_receiver_updated; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_remove_manager_and_receiver_updated (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    trove_id public.hugeint NOT NULL,
    new_remove_manager public.address NOT NULL,
    new_receiver public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_s_updated; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_s_updated (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    s public.hugeint NOT NULL,
    scale public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_scale_updated; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_scale_updated (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    current_scale public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_shut_down_from_oracle_failure; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_shut_down_from_oracle_failure (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    failed_oracle_addr public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_sorted_troves_address_changed; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_sorted_troves_address_changed (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    sorted_troves_address public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_stability_pool_address_added; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_stability_pool_address_added (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    new_stability_pool_address public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_stability_pool_address_changed; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_stability_pool_address_changed (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    stability_pool_address public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_stability_pool_coll_balance_updated; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_stability_pool_coll_balance_updated (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    new_balance public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_storage_wiped; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_storage_wiped (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_trove_manager_address_added; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_trove_manager_address_added (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    new_trove_manager_address public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_trove_manager_address_changed; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_trove_manager_address_changed (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    new_trove_manager_address public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_trove_nft_approval; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_trove_nft_approval (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    owner public.address NOT NULL,
    approved public.address NOT NULL,
    token_id public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_trove_nft_approval_for_all; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_trove_nft_approval_for_all (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    owner public.address NOT NULL,
    operator public.address NOT NULL,
    approved boolean NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_upgraded; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_upgraded (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    implementation public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: liquity_events_weth_address_changed; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_weth_address_changed (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    weth_address public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: yearn_events_approval; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.yearn_events_approval (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    owner public.address NOT NULL,
    spender public.address NOT NULL,
    value public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: yearn_events_debt_purchased; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.yearn_events_debt_purchased (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    strategy public.address NOT NULL,
    amount public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: yearn_events_debt_updated; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.yearn_events_debt_updated (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    strategy public.address NOT NULL,
    current_debt public.hugeint NOT NULL,
    new_debt public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: yearn_events_deposit; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.yearn_events_deposit (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    sender public.address NOT NULL,
    owner public.address NOT NULL,
    assets public.hugeint NOT NULL,
    shares public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: yearn_events_factory_shutdown; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.yearn_events_factory_shutdown (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: yearn_events_governance_transferred; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.yearn_events_governance_transferred (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    previous_governance public.address NOT NULL,
    new_governance public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: yearn_events_new_vault; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.yearn_events_new_vault (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    vault_address public.address NOT NULL,
    asset public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: yearn_events_removed_custom_protocol_fee; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.yearn_events_removed_custom_protocol_fee (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    vault public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: yearn_events_role_set; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.yearn_events_role_set (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    account public.address NOT NULL,
    role public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: yearn_events_shutdown; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.yearn_events_shutdown (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: yearn_events_strategy_changed; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.yearn_events_strategy_changed (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    strategy public.address NOT NULL,
    change_type public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: yearn_events_strategy_reported; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.yearn_events_strategy_reported (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    strategy public.address NOT NULL,
    gain public.hugeint NOT NULL,
    loss public.hugeint NOT NULL,
    current_debt public.hugeint NOT NULL,
    protocol_fees public.hugeint NOT NULL,
    total_fees public.hugeint NOT NULL,
    total_refunds public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: yearn_events_transfer; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.yearn_events_transfer (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    sender public.address NOT NULL,
    receiver public.address NOT NULL,
    value public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: yearn_events_update_accountant; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.yearn_events_update_accountant (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    accountant public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: yearn_events_update_auto_allocate; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.yearn_events_update_auto_allocate (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    auto_allocate boolean NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: yearn_events_update_custom_protocol_fee; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.yearn_events_update_custom_protocol_fee (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    vault public.address NOT NULL,
    new_custom_protocol_fee integer NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: yearn_events_update_default_queue; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.yearn_events_update_default_queue (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    new_default_queue public.address[] NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: yearn_events_update_deposit_hook; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.yearn_events_update_deposit_hook (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    deposit_hook public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: yearn_events_update_deposit_limit; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.yearn_events_update_deposit_limit (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    deposit_limit public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: yearn_events_update_future_role_manager; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.yearn_events_update_future_role_manager (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    future_role_manager public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: yearn_events_update_minimum_total_idle; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.yearn_events_update_minimum_total_idle (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    minimum_total_idle public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: yearn_events_update_paused; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.yearn_events_update_paused (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    paused boolean NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: yearn_events_update_pending_governance; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.yearn_events_update_pending_governance (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    new_pending_governance public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: yearn_events_update_profit_max_unlock_time; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.yearn_events_update_profit_max_unlock_time (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    profit_max_unlock_time public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: yearn_events_update_protocol_fee_bps; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.yearn_events_update_protocol_fee_bps (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    old_fee_bps integer NOT NULL,
    new_fee_bps integer NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: yearn_events_update_protocol_fee_recipient; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.yearn_events_update_protocol_fee_recipient (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    old_fee_recipient public.address NOT NULL,
    new_fee_recipient public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: yearn_events_update_role_manager; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.yearn_events_update_role_manager (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    role_manager public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: yearn_events_update_transfer_hook; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.yearn_events_update_transfer_hook (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    transfer_hook public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: yearn_events_update_use_default_queue; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.yearn_events_update_use_default_queue (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    use_default_queue boolean NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: yearn_events_update_withdraw_hook; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.yearn_events_update_withdraw_hook (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    withdraw_hook public.address NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: yearn_events_updated_max_debt_for_strategy; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.yearn_events_updated_max_debt_for_strategy (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    sender public.address NOT NULL,
    strategy public.address NOT NULL,
    new_debt public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: yearn_events_withdraw; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.yearn_events_withdraw (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    sender public.address NOT NULL,
    receiver public.address NOT NULL,
    owner public.address NOT NULL,
    assets public.hugeint NOT NULL,
    shares public.hugeint NOT NULL,
    block_timestamp timestamp without time zone
);


--
-- Name: florin_support_events_1; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.florin_support_events_1 AS
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityActivePoolAddressAddedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'newActivePoolAddress', e.new_active_pool_address) AS payload
   FROM public.liquity_events_active_pool_address_added e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityActivePoolAddressChangedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'newActivePoolAddress', e.new_active_pool_address) AS payload
   FROM public.liquity_events_active_pool_address_changed e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityActivePoolBoldDebtUpdatedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'recordedDebtSum', (e.recorded_debt_sum)::text) AS payload
   FROM public.liquity_events_active_pool_bold_debt_updated e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityActivePoolCollBalanceUpdatedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'collBalance', (e.coll_balance)::text) AS payload
   FROM public.liquity_events_active_pool_coll_balance_updated e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityAddManagerUpdatedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'troveId', (e.trove_id)::text, 'newAddManager', e.new_add_manager) AS payload
   FROM public.liquity_events_add_manager_updated e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityBUpdatedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'b', (e.b)::text, 'scale', (e.scale)::text) AS payload
   FROM public.liquity_events_b_updated e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityBaseRateUpdatedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'baseRate', (e.base_rate)::text) AS payload
   FROM public.liquity_events_base_rate_updated e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityBatchUpdatedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'interestBatchManager', e.interest_batch_manager, 'operation', e.operation, 'debt', (e.debt)::text, 'coll', (e.coll)::text, 'annualInterestRate', (e.annual_interest_rate)::text, 'annualManagementFee', (e.annual_management_fee)::text, 'totalDebtShares', (e.total_debt_shares)::text, 'debtIncreaseFromUpfrontFee', (e.debt_increase_from_upfront_fee)::text) AS payload
   FROM public.liquity_events_batch_updated e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityBatchedTroveUpdatedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'troveId', (e.trove_id)::text, 'interestBatchManager', e.interest_batch_manager, 'batchDebtShares', (e.batch_debt_shares)::text, 'coll', (e.coll)::text, 'stake', (e.stake)::text, 'snapshotOfTotalCollRedist', (e.snapshot_of_total_coll_redist)::text, 'snapshotOfTotalDebtRedist', (e.snapshot_of_total_debt_redist)::text) AS payload
   FROM public.liquity_events_batched_trove_updated e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityBoldTokenAddressChangedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'newBoldTokenAddress', e.new_bold_token_address) AS payload
   FROM public.liquity_events_bold_token_address_changed e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityBoldTokenApprovalEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'owner', e.owner, 'spender', e.spender, 'value', (e.value)::text) AS payload
   FROM public.liquity_events_bold_token_approval e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityBoldTokenTransferEvent'::text AS event_type,
    ARRAY[lower((e.from_address)::text), lower((e.to_address)::text)] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'fromAddress', e.from_address, 'toAddress', e.to_address, 'value', (e.value)::text) AS payload
   FROM public.liquity_events_bold_token_transfer e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityBorrowerOperationsAddressAddedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'newBorrowerOperationsAddress', e.new_borrower_operations_address) AS payload
   FROM public.liquity_events_borrower_operations_address_added e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityBorrowerOperationsAddressChangedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'newBorrowerOperationsAddress', e.new_borrower_operations_address) AS payload
   FROM public.liquity_events_borrower_operations_address_changed e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityCollBalanceUpdatedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'account', e.account, 'newBalance', (e.new_balance)::text) AS payload
   FROM public.liquity_events_coll_balance_updated e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityCollSentEvent'::text AS event_type,
    ARRAY[lower((e.to_address)::text)] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'toAddress', e.to_address, 'amount', (e.amount)::text) AS payload
   FROM public.liquity_events_coll_sent e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityCollSurplusPoolAddressChangedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'collSurplusPoolAddress', e.coll_surplus_pool_address) AS payload
   FROM public.liquity_events_coll_surplus_pool_address_changed e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityCollTokenAddressChangedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'newCollTokenAddress', e.new_coll_token_address) AS payload
   FROM public.liquity_events_coll_token_address_changed e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityCollateralRegistryAddressChangedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'collateralRegistryAddress', e.collateral_registry_address) AS payload
   FROM public.liquity_events_collateral_registry_address_changed e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityDefaultPoolAddressChangedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'newDefaultPoolAddress', e.new_default_pool_address) AS payload
   FROM public.liquity_events_default_pool_address_changed e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityDefaultPoolBoldDebtUpdatedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'boldDebt', (e.bold_debt)::text) AS payload
   FROM public.liquity_events_default_pool_bold_debt_updated e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityDefaultPoolCollBalanceUpdatedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'collBalance', (e.coll_balance)::text) AS payload
   FROM public.liquity_events_default_pool_coll_balance_updated e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityDepositOperationEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'depositor', e.depositor, 'operation', e.operation, 'depositLossSinceLastOperation', (e.deposit_loss_since_last_operation)::text, 'topUpOrWithdrawal', (e.top_up_or_withdrawal)::text, 'yieldGainSinceLastOperation', (e.yield_gain_since_last_operation)::text, 'yieldGainClaimed', (e.yield_gain_claimed)::text, 'ethGainSinceLastOperation', (e.eth_gain_since_last_operation)::text, 'ethGainClaimed', (e.eth_gain_claimed)::text) AS payload
   FROM public.liquity_events_deposit_operation e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityDepositUpdatedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'depositor', e.depositor, 'newDeposit', (e.new_deposit)::text, 'stashedColl', (e.stashed_coll)::text, 'snapshotP', (e.snapshot_p)::text, 'snapshotS', (e.snapshot_s)::text, 'snapshotB', (e.snapshot_b)::text, 'snapshotScale', (e.snapshot_scale)::text) AS payload
   FROM public.liquity_events_deposit_updated e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityGasPoolAddressChangedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'gasPoolAddress', e.gas_pool_address) AS payload
   FROM public.liquity_events_gas_pool_address_changed e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityHintHelpersAddressChangedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'hintHelpersAddress', e.hint_helpers_address) AS payload
   FROM public.liquity_events_hint_helpers_address_changed e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityInterestRouterAddressChangedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'interestRouterAddress', e.interest_router_address) AS payload
   FROM public.liquity_events_interest_router_address_changed e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityLastFeeOpTimeUpdatedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'lastFeeOpTime', (e.last_fee_op_time)::text) AS payload
   FROM public.liquity_events_last_fee_op_time_updated e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityLastGoodPriceUpdatedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'lastGoodPrice', (e.last_good_price)::text) AS payload
   FROM public.liquity_events_last_good_price_updated e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityLiquidationEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'debtOffsetBySp', (e.debt_offset_by_sp)::text, 'debtRedistributed', (e.debt_redistributed)::text, 'boldGasCompensation', (e.bold_gas_compensation)::text, 'collGasCompensation', (e.coll_gas_compensation)::text, 'collSentToSp', (e.coll_sent_to_sp)::text, 'collRedistributed', (e.coll_redistributed)::text, 'collSurplus', (e.coll_surplus)::text, 'lEth', (e.l_eth)::text, 'lBoldDebt', (e.l_bold_debt)::text, 'price', (e.price)::text) AS payload
   FROM public.liquity_events_liquidation e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityMetadataNftAddressChangedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'metadataNftAddress', e.metadata_nft_address) AS payload
   FROM public.liquity_events_metadata_nft_address_changed e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityMultiTroveGetterAddressChangedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'multiTroveGetterAddress', e.multi_trove_getter_address) AS payload
   FROM public.liquity_events_multi_trove_getter_address_changed e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityOperationCancelledEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'digest', e.digest) AS payload
   FROM public.liquity_events_operation_cancelled e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityOperationExecutedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'digest', e.digest) AS payload
   FROM public.liquity_events_operation_executed e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityOperationQueuedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'digest', e.digest) AS payload
   FROM public.liquity_events_operation_queued e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityOwnershipTransferredEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'previousOwner', e.previous_owner, 'newOwner', e.new_owner) AS payload
   FROM public.liquity_events_ownership_transferred e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityPUpdatedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'p', (e.p)::text) AS payload
   FROM public.liquity_events_p_updated e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityPriceFeedAddressChangedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'newPriceFeedAddress', e.new_price_feed_address) AS payload
   FROM public.liquity_events_price_feed_address_changed e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityRedemptionEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'attemptedBoldAmount', (e.attempted_bold_amount)::text, 'actualBoldAmount', (e.actual_bold_amount)::text, 'ethSent', (e.eth_sent)::text, 'ethFee', (e.eth_fee)::text, 'price', (e.price)::text, 'redemptionPrice', (e.redemption_price)::text) AS payload
   FROM public.liquity_events_redemption e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityRedemptionFeePaidToTroveEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'troveId', (e.trove_id)::text, 'ethFee', (e.eth_fee)::text) AS payload
   FROM public.liquity_events_redemption_fee_paid_to_trove e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityRemoveManagerAndReceiverUpdatedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'troveId', (e.trove_id)::text, 'newRemoveManager', e.new_remove_manager, 'newReceiver', e.new_receiver) AS payload
   FROM public.liquity_events_remove_manager_and_receiver_updated e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquitySUpdatedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 's', (e.s)::text, 'scale', (e.scale)::text) AS payload
   FROM public.liquity_events_s_updated e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityScaleUpdatedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'currentScale', (e.current_scale)::text) AS payload
   FROM public.liquity_events_scale_updated e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityShutDownFromOracleFailureEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'failedOracleAddr', e.failed_oracle_addr) AS payload
   FROM public.liquity_events_shut_down_from_oracle_failure e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquitySortedTrovesAddressChangedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'sortedTrovesAddress', e.sorted_troves_address) AS payload
   FROM public.liquity_events_sorted_troves_address_changed e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityStabilityPoolAddressAddedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'newStabilityPoolAddress', e.new_stability_pool_address) AS payload
   FROM public.liquity_events_stability_pool_address_added e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityStabilityPoolAddressChangedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'stabilityPoolAddress', e.stability_pool_address) AS payload
   FROM public.liquity_events_stability_pool_address_changed e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityStabilityPoolBoldBalanceUpdatedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'newBalance', (e.new_balance)::text) AS payload
   FROM public.liquity_events_stability_pool_bold_balance_updated e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityStabilityPoolCollBalanceUpdatedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'newBalance', (e.new_balance)::text) AS payload
   FROM public.liquity_events_stability_pool_coll_balance_updated e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityStorageWipedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr) AS payload
   FROM public.liquity_events_storage_wiped e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityTroveManagerAddressAddedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'newTroveManagerAddress', e.new_trove_manager_address) AS payload
   FROM public.liquity_events_trove_manager_address_added e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityTroveManagerAddressChangedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'newTroveManagerAddress', e.new_trove_manager_address) AS payload
   FROM public.liquity_events_trove_manager_address_changed e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityTroveNftAddressChangedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'newTroveNftAddress', e.new_trove_nft_address) AS payload
   FROM public.liquity_events_trove_nft_address_changed e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityTroveNftApprovalEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'owner', e.owner, 'approved', e.approved, 'tokenId', (e.token_id)::text) AS payload
   FROM public.liquity_events_trove_nft_approval e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityTroveNftApprovalForAllEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'owner', e.owner, 'operator', e.operator, 'approved', e.approved) AS payload
   FROM public.liquity_events_trove_nft_approval_for_all e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityTroveNftTransferEvent'::text AS event_type,
    ARRAY[lower((e.from_address)::text), lower((e.to_address)::text)] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'fromAddress', e.from_address, 'toAddress', e.to_address, 'tokenId', (e.token_id)::text) AS payload
   FROM public.liquity_events_trove_nft_transfer e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityTroveOperationEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'troveId', (e.trove_id)::text, 'operation', e.operation, 'annualInterestRate', (e.annual_interest_rate)::text, 'debtIncreaseFromRedist', (e.debt_increase_from_redist)::text, 'debtIncreaseFromUpfrontFee', (e.debt_increase_from_upfront_fee)::text, 'debtChangeFromOperation', (e.debt_change_from_operation)::text, 'collIncreaseFromRedist', (e.coll_increase_from_redist)::text, 'collChangeFromOperation', (e.coll_change_from_operation)::text) AS payload
   FROM public.liquity_events_trove_operation e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityTroveUpdatedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'troveId', (e.trove_id)::text, 'debt', (e.debt)::text, 'coll', (e.coll)::text, 'stake', (e.stake)::text, 'annualInterestRate', (e.annual_interest_rate)::text, 'snapshotOfTotalCollRedist', (e.snapshot_of_total_coll_redist)::text, 'snapshotOfTotalDebtRedist', (e.snapshot_of_total_debt_redist)::text) AS payload
   FROM public.liquity_events_trove_updated e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityUpgradedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'implementation', e.implementation) AS payload
   FROM public.liquity_events_upgraded e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'LiquityWethAddressChangedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'wethAddress', e.weth_address) AS payload
   FROM public.liquity_events_weth_address_changed e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'YearnApprovalEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'owner', e.owner, 'spender', e.spender, 'value', (e.value)::text) AS payload
   FROM public.yearn_events_approval e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'YearnDebtPurchasedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'strategy', e.strategy, 'amount', (e.amount)::text) AS payload
   FROM public.yearn_events_debt_purchased e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'YearnDebtUpdatedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'strategy', e.strategy, 'currentDebt', (e.current_debt)::text, 'newDebt', (e.new_debt)::text) AS payload
   FROM public.yearn_events_debt_updated e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'YearnDepositEvent'::text AS event_type,
    ARRAY[lower((e.sender)::text)] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'sender', e.sender, 'owner', e.owner, 'assets', (e.assets)::text, 'shares', (e.shares)::text) AS payload
   FROM public.yearn_events_deposit e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'YearnFactoryShutdownEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr) AS payload
   FROM public.yearn_events_factory_shutdown e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'YearnGovernanceTransferredEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'previousGovernance', e.previous_governance, 'newGovernance', e.new_governance) AS payload
   FROM public.yearn_events_governance_transferred e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'YearnNewVaultEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'vaultAddress', e.vault_address, 'asset', e.asset) AS payload
   FROM public.yearn_events_new_vault e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'YearnRemovedCustomProtocolFeeEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'vault', e.vault) AS payload
   FROM public.yearn_events_removed_custom_protocol_fee e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'YearnRoleSetEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'account', e.account, 'role', (e.role)::text) AS payload
   FROM public.yearn_events_role_set e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'YearnShutdownEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr) AS payload
   FROM public.yearn_events_shutdown e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'YearnStrategyChangedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'strategy', e.strategy, 'changeType', (e.change_type)::text) AS payload
   FROM public.yearn_events_strategy_changed e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'YearnStrategyReportedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'strategy', e.strategy, 'gain', (e.gain)::text, 'loss', (e.loss)::text, 'currentDebt', (e.current_debt)::text, 'protocolFees', (e.protocol_fees)::text, 'totalFees', (e.total_fees)::text, 'totalRefunds', (e.total_refunds)::text) AS payload
   FROM public.yearn_events_strategy_reported e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'YearnTransferEvent'::text AS event_type,
    ARRAY[lower((e.sender)::text), lower((e.receiver)::text)] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'sender', e.sender, 'receiver', e.receiver, 'value', (e.value)::text) AS payload
   FROM public.yearn_events_transfer e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'YearnUpdateAccountantEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'accountant', e.accountant) AS payload
   FROM public.yearn_events_update_accountant e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'YearnUpdateAutoAllocateEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'autoAllocate', e.auto_allocate) AS payload
   FROM public.yearn_events_update_auto_allocate e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'YearnUpdateCustomProtocolFeeEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'vault', e.vault, 'newCustomProtocolFee', e.new_custom_protocol_fee) AS payload
   FROM public.yearn_events_update_custom_protocol_fee e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'YearnUpdateDefaultQueueEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'newDefaultQueue', e.new_default_queue) AS payload
   FROM public.yearn_events_update_default_queue e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'YearnUpdateDepositHookEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'depositHook', e.deposit_hook) AS payload
   FROM public.yearn_events_update_deposit_hook e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'YearnUpdateDepositLimitEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'depositLimit', (e.deposit_limit)::text) AS payload
   FROM public.yearn_events_update_deposit_limit e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'YearnUpdateFutureRoleManagerEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'futureRoleManager', e.future_role_manager) AS payload
   FROM public.yearn_events_update_future_role_manager e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'YearnUpdateMinimumTotalIdleEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'minimumTotalIdle', (e.minimum_total_idle)::text) AS payload
   FROM public.yearn_events_update_minimum_total_idle e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'YearnUpdatePausedEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'paused', e.paused) AS payload
   FROM public.yearn_events_update_paused e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'YearnUpdatePendingGovernanceEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'newPendingGovernance', e.new_pending_governance) AS payload
   FROM public.yearn_events_update_pending_governance e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'YearnUpdateProfitMaxUnlockTimeEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'profitMaxUnlockTime', (e.profit_max_unlock_time)::text) AS payload
   FROM public.yearn_events_update_profit_max_unlock_time e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'YearnUpdateProtocolFeeBpsEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'oldFeeBps', e.old_fee_bps, 'newFeeBps', e.new_fee_bps) AS payload
   FROM public.yearn_events_update_protocol_fee_bps e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'YearnUpdateProtocolFeeRecipientEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'oldFeeRecipient', e.old_fee_recipient, 'newFeeRecipient', e.new_fee_recipient) AS payload
   FROM public.yearn_events_update_protocol_fee_recipient e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'YearnUpdateRoleManagerEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'roleManager', e.role_manager) AS payload
   FROM public.yearn_events_update_role_manager e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'YearnUpdateTransferHookEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'transferHook', e.transfer_hook) AS payload
   FROM public.yearn_events_update_transfer_hook e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'YearnUpdateUseDefaultQueueEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'useDefaultQueue', e.use_default_queue) AS payload
   FROM public.yearn_events_update_use_default_queue e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'YearnUpdateWithdrawHookEvent'::text AS event_type,
    ARRAY[]::text[] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'withdrawHook', e.withdraw_hook) AS payload
   FROM public.yearn_events_update_withdraw_hook e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'YearnUpdatedMaxDebtForStrategyEvent'::text AS event_type,
    ARRAY[lower((e.sender)::text)] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'sender', e.sender, 'strategy', e.strategy, 'newDebt', (e.new_debt)::text) AS payload
   FROM public.yearn_events_updated_max_debt_for_strategy e
UNION ALL
 SELECT e.id,
    e.block_hash,
    e.transaction_hash,
    e.block_number,
    e.emitter_addr,
    'YearnWithdrawEvent'::text AS event_type,
    ARRAY[lower((e.sender)::text), lower((e.receiver)::text)] AS participants,
    jsonb_build_object('id', e.id, 'createdBy', (e.created_by)::text, 'blockHash', e.block_hash, 'transactionHash', e.transaction_hash, 'blockNumber', e.block_number, 'emitterAddr', e.emitter_addr, 'sender', e.sender, 'receiver', e.receiver, 'owner', e.owner, 'assets', (e.assets)::text, 'shares', (e.shares)::text) AS payload
   FROM public.yearn_events_withdraw e;


--
-- Name: liquidations_current_positions_1; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.liquidations_current_positions_1 AS
 SELECT trove_id AS id,
    coll AS collateral,
    debt,
    annual_interest_rate AS interest_rate,
    block_timestamp
   FROM public.florin_outstanding_positions_2;


--
-- Name: liquidations_migrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquidations_migrations (
    version character varying(255) NOT NULL
);


--
-- Name: liquidator_bot_liquidation_1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquidator_bot_liquidation_1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    trove_id public.hugeint NOT NULL,
    transaction_hash public.hash NOT NULL
);


--
-- Name: liquidator_bot_liquidation_1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquidator_bot_liquidation_1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquidator_bot_liquidation_1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquidator_bot_liquidation_1_id_seq OWNED BY public.liquidator_bot_liquidation_1.id;


--
-- Name: liquidator_position_update_log_1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquidator_position_update_log_1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    trove_id public.hugeint NOT NULL,
    batch_id public.hugeint,
    col double precision NOT NULL,
    debt double precision NOT NULL,
    interest double precision NOT NULL
);


--
-- Name: liquidator_position_update_log_1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquidator_position_update_log_1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquidator_position_update_log_1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquidator_position_update_log_1_id_seq OWNED BY public.liquidator_position_update_log_1.id;


--
-- Name: liquity_events_active_pool_address_added_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_active_pool_address_added_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_active_pool_address_added_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_active_pool_address_added_id_seq OWNED BY public.liquity_events_active_pool_address_added.id;


--
-- Name: liquity_events_active_pool_address_added_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_active_pool_address_added_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    new_active_pool_address public.address NOT NULL
);


--
-- Name: liquity_events_active_pool_address_added_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_active_pool_address_added_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_active_pool_address_added_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_active_pool_address_added_testnet_v1_id_seq OWNED BY public.liquity_events_active_pool_address_added_testnet_v1.id;


--
-- Name: liquity_events_active_pool_address_changed_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_active_pool_address_changed_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_active_pool_address_changed_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_active_pool_address_changed_id_seq OWNED BY public.liquity_events_active_pool_address_changed.id;


--
-- Name: liquity_events_active_pool_address_changed_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_active_pool_address_changed_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    new_active_pool_address public.address NOT NULL
);


--
-- Name: liquity_events_active_pool_address_changed_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_active_pool_address_changed_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_active_pool_address_changed_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_active_pool_address_changed_testnet_v1_id_seq OWNED BY public.liquity_events_active_pool_address_changed_testnet_v1.id;


--
-- Name: liquity_events_active_pool_bold_debt_updated_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_active_pool_bold_debt_updated_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_active_pool_bold_debt_updated_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_active_pool_bold_debt_updated_id_seq OWNED BY public.liquity_events_active_pool_bold_debt_updated.id;


--
-- Name: liquity_events_active_pool_bold_debt_updated_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_active_pool_bold_debt_updated_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    recorded_debt_sum public.hugeint NOT NULL
);


--
-- Name: liquity_events_active_pool_bold_debt_updated_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_active_pool_bold_debt_updated_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_active_pool_bold_debt_updated_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_active_pool_bold_debt_updated_testnet_v1_id_seq OWNED BY public.liquity_events_active_pool_bold_debt_updated_testnet_v1.id;


--
-- Name: liquity_events_active_pool_coll_balance_updated_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_active_pool_coll_balance_updated_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_active_pool_coll_balance_updated_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_active_pool_coll_balance_updated_id_seq OWNED BY public.liquity_events_active_pool_coll_balance_updated.id;


--
-- Name: liquity_events_active_pool_coll_balance_updated_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_active_pool_coll_balance_updated_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    coll_balance public.hugeint NOT NULL
);


--
-- Name: liquity_events_active_pool_coll_balance_updated_testnet__id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_active_pool_coll_balance_updated_testnet__id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_active_pool_coll_balance_updated_testnet__id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_active_pool_coll_balance_updated_testnet__id_seq OWNED BY public.liquity_events_active_pool_coll_balance_updated_testnet_v1.id;


--
-- Name: liquity_events_add_manager_updated_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_add_manager_updated_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_add_manager_updated_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_add_manager_updated_id_seq OWNED BY public.liquity_events_add_manager_updated.id;


--
-- Name: liquity_events_add_manager_updated_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_add_manager_updated_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    trove_id public.hugeint NOT NULL,
    new_add_manager public.address NOT NULL
);


--
-- Name: liquity_events_add_manager_updated_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_add_manager_updated_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_add_manager_updated_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_add_manager_updated_testnet_v1_id_seq OWNED BY public.liquity_events_add_manager_updated_testnet_v1.id;


--
-- Name: liquity_events_b_updated_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_b_updated_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_b_updated_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_b_updated_id_seq OWNED BY public.liquity_events_b_updated.id;


--
-- Name: liquity_events_b_updated_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_b_updated_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    b public.hugeint NOT NULL,
    scale public.hugeint NOT NULL
);


--
-- Name: liquity_events_b_updated_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_b_updated_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_b_updated_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_b_updated_testnet_v1_id_seq OWNED BY public.liquity_events_b_updated_testnet_v1.id;


--
-- Name: liquity_events_base_rate_updated_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_base_rate_updated_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_base_rate_updated_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_base_rate_updated_id_seq OWNED BY public.liquity_events_base_rate_updated.id;


--
-- Name: liquity_events_base_rate_updated_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_base_rate_updated_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    base_rate public.hugeint NOT NULL
);


--
-- Name: liquity_events_base_rate_updated_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_base_rate_updated_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_base_rate_updated_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_base_rate_updated_testnet_v1_id_seq OWNED BY public.liquity_events_base_rate_updated_testnet_v1.id;


--
-- Name: liquity_events_batch_updated_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_batch_updated_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_batch_updated_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_batch_updated_id_seq OWNED BY public.liquity_events_batch_updated.id;


--
-- Name: liquity_events_batch_updated_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_batch_updated_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    interest_batch_manager public.address NOT NULL,
    operation integer NOT NULL,
    debt public.hugeint NOT NULL,
    coll public.hugeint NOT NULL,
    annual_interest_rate public.hugeint NOT NULL,
    annual_management_fee public.hugeint NOT NULL,
    total_debt_shares public.hugeint NOT NULL,
    debt_increase_from_upfront_fee public.hugeint NOT NULL
);


--
-- Name: liquity_events_batch_updated_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_batch_updated_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_batch_updated_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_batch_updated_testnet_v1_id_seq OWNED BY public.liquity_events_batch_updated_testnet_v1.id;


--
-- Name: liquity_events_batched_trove_updated_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_batched_trove_updated_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_batched_trove_updated_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_batched_trove_updated_id_seq OWNED BY public.liquity_events_batched_trove_updated.id;


--
-- Name: liquity_events_batched_trove_updated_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_batched_trove_updated_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    trove_id public.hugeint NOT NULL,
    interest_batch_manager public.address NOT NULL,
    batch_debt_shares public.hugeint NOT NULL,
    coll public.hugeint NOT NULL,
    stake public.hugeint NOT NULL,
    snapshot_of_total_coll_redist public.hugeint NOT NULL,
    snapshot_of_total_debt_redist public.hugeint NOT NULL
);


--
-- Name: liquity_events_batched_trove_updated_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_batched_trove_updated_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_batched_trove_updated_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_batched_trove_updated_testnet_v1_id_seq OWNED BY public.liquity_events_batched_trove_updated_testnet_v1.id;


--
-- Name: liquity_events_bold_token_address_changed_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_bold_token_address_changed_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_bold_token_address_changed_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_bold_token_address_changed_id_seq OWNED BY public.liquity_events_bold_token_address_changed.id;


--
-- Name: liquity_events_bold_token_address_changed_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_bold_token_address_changed_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    new_bold_token_address public.address NOT NULL
);


--
-- Name: liquity_events_bold_token_address_changed_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_bold_token_address_changed_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_bold_token_address_changed_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_bold_token_address_changed_testnet_v1_id_seq OWNED BY public.liquity_events_bold_token_address_changed_testnet_v1.id;


--
-- Name: liquity_events_bold_token_approval_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_bold_token_approval_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_bold_token_approval_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_bold_token_approval_id_seq OWNED BY public.liquity_events_bold_token_approval.id;


--
-- Name: liquity_events_bold_token_approval_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_bold_token_approval_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    owner public.address NOT NULL,
    spender public.address NOT NULL,
    value public.hugeint NOT NULL
);


--
-- Name: liquity_events_bold_token_approval_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_bold_token_approval_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_bold_token_approval_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_bold_token_approval_testnet_v1_id_seq OWNED BY public.liquity_events_bold_token_approval_testnet_v1.id;


--
-- Name: liquity_events_bold_token_transfer_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_bold_token_transfer_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_bold_token_transfer_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_bold_token_transfer_id_seq OWNED BY public.liquity_events_bold_token_transfer.id;


--
-- Name: liquity_events_bold_token_transfer_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_bold_token_transfer_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    from_address public.address NOT NULL,
    to_address public.address NOT NULL,
    value public.hugeint NOT NULL
);


--
-- Name: liquity_events_bold_token_transfer_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_bold_token_transfer_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_bold_token_transfer_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_bold_token_transfer_testnet_v1_id_seq OWNED BY public.liquity_events_bold_token_transfer_testnet_v1.id;


--
-- Name: liquity_events_borrower_operations_address_added_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_borrower_operations_address_added_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_borrower_operations_address_added_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_borrower_operations_address_added_id_seq OWNED BY public.liquity_events_borrower_operations_address_added.id;


--
-- Name: liquity_events_borrower_operations_address_added_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_borrower_operations_address_added_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    new_borrower_operations_address public.address NOT NULL
);


--
-- Name: liquity_events_borrower_operations_address_added_testnet_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_borrower_operations_address_added_testnet_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_borrower_operations_address_added_testnet_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_borrower_operations_address_added_testnet_id_seq OWNED BY public.liquity_events_borrower_operations_address_added_testnet_v1.id;


--
-- Name: liquity_events_borrower_operations_address_changed_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_borrower_operations_address_changed_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_borrower_operations_address_changed_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_borrower_operations_address_changed_id_seq OWNED BY public.liquity_events_borrower_operations_address_changed.id;


--
-- Name: liquity_events_borrower_operations_address_changed_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_borrower_operations_address_changed_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    new_borrower_operations_address public.address NOT NULL
);


--
-- Name: liquity_events_borrower_operations_address_changed_testn_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_borrower_operations_address_changed_testn_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_borrower_operations_address_changed_testn_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_borrower_operations_address_changed_testn_id_seq OWNED BY public.liquity_events_borrower_operations_address_changed_testnet_v1.id;


--
-- Name: liquity_events_coll_balance_updated_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_coll_balance_updated_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_coll_balance_updated_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_coll_balance_updated_id_seq OWNED BY public.liquity_events_coll_balance_updated.id;


--
-- Name: liquity_events_coll_balance_updated_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_coll_balance_updated_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    account public.address NOT NULL,
    new_balance public.hugeint NOT NULL
);


--
-- Name: liquity_events_coll_balance_updated_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_coll_balance_updated_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_coll_balance_updated_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_coll_balance_updated_testnet_v1_id_seq OWNED BY public.liquity_events_coll_balance_updated_testnet_v1.id;


--
-- Name: liquity_events_coll_sent_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_coll_sent_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_coll_sent_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_coll_sent_id_seq OWNED BY public.liquity_events_coll_sent.id;


--
-- Name: liquity_events_coll_sent_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_coll_sent_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    to_address public.address NOT NULL,
    amount public.hugeint NOT NULL
);


--
-- Name: liquity_events_coll_sent_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_coll_sent_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_coll_sent_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_coll_sent_testnet_v1_id_seq OWNED BY public.liquity_events_coll_sent_testnet_v1.id;


--
-- Name: liquity_events_coll_surplus_pool_address_changed_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_coll_surplus_pool_address_changed_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_coll_surplus_pool_address_changed_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_coll_surplus_pool_address_changed_id_seq OWNED BY public.liquity_events_coll_surplus_pool_address_changed.id;


--
-- Name: liquity_events_coll_surplus_pool_address_changed_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_coll_surplus_pool_address_changed_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    coll_surplus_pool_address public.address NOT NULL
);


--
-- Name: liquity_events_coll_surplus_pool_address_changed_testnet_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_coll_surplus_pool_address_changed_testnet_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_coll_surplus_pool_address_changed_testnet_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_coll_surplus_pool_address_changed_testnet_id_seq OWNED BY public.liquity_events_coll_surplus_pool_address_changed_testnet_v1.id;


--
-- Name: liquity_events_coll_token_address_changed_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_coll_token_address_changed_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_coll_token_address_changed_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_coll_token_address_changed_id_seq OWNED BY public.liquity_events_coll_token_address_changed.id;


--
-- Name: liquity_events_coll_token_address_changed_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_coll_token_address_changed_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    new_coll_token_address public.address NOT NULL
);


--
-- Name: liquity_events_coll_token_address_changed_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_coll_token_address_changed_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_coll_token_address_changed_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_coll_token_address_changed_testnet_v1_id_seq OWNED BY public.liquity_events_coll_token_address_changed_testnet_v1.id;


--
-- Name: liquity_events_collateral_registry_address_changed_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_collateral_registry_address_changed_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_collateral_registry_address_changed_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_collateral_registry_address_changed_id_seq OWNED BY public.liquity_events_collateral_registry_address_changed.id;


--
-- Name: liquity_events_collateral_registry_address_changed_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_collateral_registry_address_changed_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    collateral_registry_address public.address NOT NULL
);


--
-- Name: liquity_events_collateral_registry_address_changed_testn_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_collateral_registry_address_changed_testn_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_collateral_registry_address_changed_testn_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_collateral_registry_address_changed_testn_id_seq OWNED BY public.liquity_events_collateral_registry_address_changed_testnet_v1.id;


--
-- Name: liquity_events_default_pool_address_changed_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_default_pool_address_changed_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_default_pool_address_changed_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_default_pool_address_changed_id_seq OWNED BY public.liquity_events_default_pool_address_changed.id;


--
-- Name: liquity_events_default_pool_address_changed_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_default_pool_address_changed_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    new_default_pool_address public.address NOT NULL
);


--
-- Name: liquity_events_default_pool_address_changed_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_default_pool_address_changed_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_default_pool_address_changed_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_default_pool_address_changed_testnet_v1_id_seq OWNED BY public.liquity_events_default_pool_address_changed_testnet_v1.id;


--
-- Name: liquity_events_default_pool_bold_debt_updated_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_default_pool_bold_debt_updated_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_default_pool_bold_debt_updated_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_default_pool_bold_debt_updated_id_seq OWNED BY public.liquity_events_default_pool_bold_debt_updated.id;


--
-- Name: liquity_events_default_pool_bold_debt_updated_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_default_pool_bold_debt_updated_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    bold_debt public.hugeint NOT NULL
);


--
-- Name: liquity_events_default_pool_bold_debt_updated_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_default_pool_bold_debt_updated_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_default_pool_bold_debt_updated_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_default_pool_bold_debt_updated_testnet_v1_id_seq OWNED BY public.liquity_events_default_pool_bold_debt_updated_testnet_v1.id;


--
-- Name: liquity_events_default_pool_coll_balance_updated_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_default_pool_coll_balance_updated_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_default_pool_coll_balance_updated_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_default_pool_coll_balance_updated_id_seq OWNED BY public.liquity_events_default_pool_coll_balance_updated.id;


--
-- Name: liquity_events_default_pool_coll_balance_updated_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_default_pool_coll_balance_updated_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    coll_balance public.hugeint NOT NULL
);


--
-- Name: liquity_events_default_pool_coll_balance_updated_testnet_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_default_pool_coll_balance_updated_testnet_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_default_pool_coll_balance_updated_testnet_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_default_pool_coll_balance_updated_testnet_id_seq OWNED BY public.liquity_events_default_pool_coll_balance_updated_testnet_v1.id;


--
-- Name: liquity_events_deposit_operation_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_deposit_operation_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_deposit_operation_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_deposit_operation_id_seq OWNED BY public.liquity_events_deposit_operation.id;


--
-- Name: liquity_events_deposit_operation_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_deposit_operation_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    depositor public.address NOT NULL,
    operation integer NOT NULL,
    deposit_loss_since_last_operation public.hugeint NOT NULL,
    top_up_or_withdrawal public.hugeint NOT NULL,
    yield_gain_since_last_operation public.hugeint NOT NULL,
    yield_gain_claimed public.hugeint NOT NULL,
    eth_gain_since_last_operation public.hugeint NOT NULL,
    eth_gain_claimed public.hugeint NOT NULL
);


--
-- Name: liquity_events_deposit_operation_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_deposit_operation_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_deposit_operation_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_deposit_operation_testnet_v1_id_seq OWNED BY public.liquity_events_deposit_operation_testnet_v1.id;


--
-- Name: liquity_events_deposit_updated_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_deposit_updated_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_deposit_updated_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_deposit_updated_id_seq OWNED BY public.liquity_events_deposit_updated.id;


--
-- Name: liquity_events_deposit_updated_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_deposit_updated_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    depositor public.address NOT NULL,
    new_deposit public.hugeint NOT NULL,
    stashed_coll public.hugeint NOT NULL,
    snapshot_p public.hugeint NOT NULL,
    snapshot_s public.hugeint NOT NULL,
    snapshot_b public.hugeint NOT NULL,
    snapshot_scale public.hugeint NOT NULL
);


--
-- Name: liquity_events_deposit_updated_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_deposit_updated_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_deposit_updated_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_deposit_updated_testnet_v1_id_seq OWNED BY public.liquity_events_deposit_updated_testnet_v1.id;


--
-- Name: liquity_events_gas_pool_address_changed_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_gas_pool_address_changed_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_gas_pool_address_changed_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_gas_pool_address_changed_id_seq OWNED BY public.liquity_events_gas_pool_address_changed.id;


--
-- Name: liquity_events_gas_pool_address_changed_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_gas_pool_address_changed_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    gas_pool_address public.address NOT NULL
);


--
-- Name: liquity_events_gas_pool_address_changed_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_gas_pool_address_changed_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_gas_pool_address_changed_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_gas_pool_address_changed_testnet_v1_id_seq OWNED BY public.liquity_events_gas_pool_address_changed_testnet_v1.id;


--
-- Name: liquity_events_hint_helpers_address_changed_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_hint_helpers_address_changed_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_hint_helpers_address_changed_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_hint_helpers_address_changed_id_seq OWNED BY public.liquity_events_hint_helpers_address_changed.id;


--
-- Name: liquity_events_hint_helpers_address_changed_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_hint_helpers_address_changed_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    hint_helpers_address public.address NOT NULL
);


--
-- Name: liquity_events_hint_helpers_address_changed_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_hint_helpers_address_changed_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_hint_helpers_address_changed_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_hint_helpers_address_changed_testnet_v1_id_seq OWNED BY public.liquity_events_hint_helpers_address_changed_testnet_v1.id;


--
-- Name: liquity_events_holiday_word_updated; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_holiday_word_updated (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    block_timestamp timestamp without time zone NOT NULL,
    emitter_addr public.address NOT NULL,
    key public.hugeint NOT NULL,
    new_value public.hugeint NOT NULL
);


--
-- Name: liquity_events_holiday_word_updated_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_holiday_word_updated_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_holiday_word_updated_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_holiday_word_updated_id_seq OWNED BY public.liquity_events_holiday_word_updated.id;


--
-- Name: liquity_events_interest_router_address_changed_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_interest_router_address_changed_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_interest_router_address_changed_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_interest_router_address_changed_id_seq OWNED BY public.liquity_events_interest_router_address_changed.id;


--
-- Name: liquity_events_interest_router_address_changed_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_interest_router_address_changed_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    interest_router_address public.address NOT NULL
);


--
-- Name: liquity_events_interest_router_address_changed_testnet_v_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_interest_router_address_changed_testnet_v_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_interest_router_address_changed_testnet_v_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_interest_router_address_changed_testnet_v_id_seq OWNED BY public.liquity_events_interest_router_address_changed_testnet_v1.id;


--
-- Name: liquity_events_last_fee_op_time_updated_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_last_fee_op_time_updated_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_last_fee_op_time_updated_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_last_fee_op_time_updated_id_seq OWNED BY public.liquity_events_last_fee_op_time_updated.id;


--
-- Name: liquity_events_last_fee_op_time_updated_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_last_fee_op_time_updated_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    last_fee_op_time public.hugeint NOT NULL
);


--
-- Name: liquity_events_last_fee_op_time_updated_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_last_fee_op_time_updated_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_last_fee_op_time_updated_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_last_fee_op_time_updated_testnet_v1_id_seq OWNED BY public.liquity_events_last_fee_op_time_updated_testnet_v1.id;


--
-- Name: liquity_events_last_good_price_updated_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_last_good_price_updated_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_last_good_price_updated_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_last_good_price_updated_id_seq OWNED BY public.liquity_events_last_good_price_updated.id;


--
-- Name: liquity_events_last_good_price_updated_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_last_good_price_updated_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    last_good_price public.hugeint NOT NULL
);


--
-- Name: liquity_events_last_good_price_updated_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_last_good_price_updated_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_last_good_price_updated_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_last_good_price_updated_testnet_v1_id_seq OWNED BY public.liquity_events_last_good_price_updated_testnet_v1.id;


--
-- Name: liquity_events_liquidation_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_liquidation_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_liquidation_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_liquidation_id_seq OWNED BY public.liquity_events_liquidation.id;


--
-- Name: liquity_events_liquidation_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_liquidation_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    debt_offset_by_sp public.hugeint NOT NULL,
    debt_redistributed public.hugeint NOT NULL,
    bold_gas_compensation public.hugeint NOT NULL,
    coll_gas_compensation public.hugeint NOT NULL,
    coll_sent_to_sp public.hugeint NOT NULL,
    coll_redistributed public.hugeint NOT NULL,
    coll_surplus public.hugeint NOT NULL,
    l_eth public.hugeint NOT NULL,
    l_bold_debt public.hugeint NOT NULL,
    price public.hugeint NOT NULL
);


--
-- Name: liquity_events_liquidation_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_liquidation_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_liquidation_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_liquidation_testnet_v1_id_seq OWNED BY public.liquity_events_liquidation_testnet_v1.id;


--
-- Name: liquity_events_metadata_nft_address_changed_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_metadata_nft_address_changed_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_metadata_nft_address_changed_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_metadata_nft_address_changed_id_seq OWNED BY public.liquity_events_metadata_nft_address_changed.id;


--
-- Name: liquity_events_metadata_nft_address_changed_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_metadata_nft_address_changed_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    metadata_nft_address public.address NOT NULL
);


--
-- Name: liquity_events_metadata_nft_address_changed_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_metadata_nft_address_changed_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_metadata_nft_address_changed_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_metadata_nft_address_changed_testnet_v1_id_seq OWNED BY public.liquity_events_metadata_nft_address_changed_testnet_v1.id;


--
-- Name: liquity_events_multi_trove_getter_address_changed_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_multi_trove_getter_address_changed_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_multi_trove_getter_address_changed_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_multi_trove_getter_address_changed_id_seq OWNED BY public.liquity_events_multi_trove_getter_address_changed.id;


--
-- Name: liquity_events_multi_trove_getter_address_changed_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_multi_trove_getter_address_changed_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    multi_trove_getter_address public.address NOT NULL
);


--
-- Name: liquity_events_multi_trove_getter_address_changed_testne_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_multi_trove_getter_address_changed_testne_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_multi_trove_getter_address_changed_testne_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_multi_trove_getter_address_changed_testne_id_seq OWNED BY public.liquity_events_multi_trove_getter_address_changed_testnet_v1.id;


--
-- Name: liquity_events_operation_cancelled_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_operation_cancelled_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_operation_cancelled_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_operation_cancelled_id_seq OWNED BY public.liquity_events_operation_cancelled.id;


--
-- Name: liquity_events_operation_executed_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_operation_executed_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_operation_executed_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_operation_executed_id_seq OWNED BY public.liquity_events_operation_executed.id;


--
-- Name: liquity_events_operation_queued_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_operation_queued_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_operation_queued_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_operation_queued_id_seq OWNED BY public.liquity_events_operation_queued.id;


--
-- Name: liquity_events_ownership_transferred_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_ownership_transferred_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_ownership_transferred_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_ownership_transferred_id_seq OWNED BY public.liquity_events_ownership_transferred.id;


--
-- Name: liquity_events_ownership_transferred_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_ownership_transferred_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    previous_owner public.address NOT NULL,
    new_owner public.address NOT NULL
);


--
-- Name: liquity_events_ownership_transferred_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_ownership_transferred_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_ownership_transferred_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_ownership_transferred_testnet_v1_id_seq OWNED BY public.liquity_events_ownership_transferred_testnet_v1.id;


--
-- Name: liquity_events_p_updated_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_p_updated_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_p_updated_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_p_updated_id_seq OWNED BY public.liquity_events_p_updated.id;


--
-- Name: liquity_events_p_updated_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_p_updated_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    p public.hugeint NOT NULL
);


--
-- Name: liquity_events_p_updated_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_p_updated_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_p_updated_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_p_updated_testnet_v1_id_seq OWNED BY public.liquity_events_p_updated_testnet_v1.id;


--
-- Name: liquity_events_price_feed_address_changed_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_price_feed_address_changed_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_price_feed_address_changed_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_price_feed_address_changed_id_seq OWNED BY public.liquity_events_price_feed_address_changed.id;


--
-- Name: liquity_events_price_feed_address_changed_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_price_feed_address_changed_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    new_price_feed_address public.address NOT NULL
);


--
-- Name: liquity_events_price_feed_address_changed_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_price_feed_address_changed_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_price_feed_address_changed_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_price_feed_address_changed_testnet_v1_id_seq OWNED BY public.liquity_events_price_feed_address_changed_testnet_v1.id;


--
-- Name: liquity_events_redemption_fee_paid_to_trove_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_redemption_fee_paid_to_trove_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_redemption_fee_paid_to_trove_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_redemption_fee_paid_to_trove_id_seq OWNED BY public.liquity_events_redemption_fee_paid_to_trove.id;


--
-- Name: liquity_events_redemption_fee_paid_to_trove_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_redemption_fee_paid_to_trove_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    trove_id public.hugeint NOT NULL,
    eth_fee public.hugeint NOT NULL
);


--
-- Name: liquity_events_redemption_fee_paid_to_trove_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_redemption_fee_paid_to_trove_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_redemption_fee_paid_to_trove_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_redemption_fee_paid_to_trove_testnet_v1_id_seq OWNED BY public.liquity_events_redemption_fee_paid_to_trove_testnet_v1.id;


--
-- Name: liquity_events_redemption_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_redemption_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_redemption_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_redemption_id_seq OWNED BY public.liquity_events_redemption.id;


--
-- Name: liquity_events_redemption_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_redemption_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    attempted_bold_amount public.hugeint NOT NULL,
    actual_bold_amount public.hugeint NOT NULL,
    eth_sent public.hugeint NOT NULL,
    eth_fee public.hugeint NOT NULL,
    price public.hugeint NOT NULL,
    redemption_price public.hugeint NOT NULL
);


--
-- Name: liquity_events_redemption_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_redemption_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_redemption_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_redemption_testnet_v1_id_seq OWNED BY public.liquity_events_redemption_testnet_v1.id;


--
-- Name: liquity_events_remove_manager_and_receiver_updated_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_remove_manager_and_receiver_updated_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_remove_manager_and_receiver_updated_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_remove_manager_and_receiver_updated_id_seq OWNED BY public.liquity_events_remove_manager_and_receiver_updated.id;


--
-- Name: liquity_events_remove_manager_and_receiver_updated_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_remove_manager_and_receiver_updated_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    trove_id public.hugeint NOT NULL,
    new_remove_manager public.address NOT NULL,
    new_receiver public.address NOT NULL
);


--
-- Name: liquity_events_remove_manager_and_receiver_updated_testn_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_remove_manager_and_receiver_updated_testn_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_remove_manager_and_receiver_updated_testn_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_remove_manager_and_receiver_updated_testn_id_seq OWNED BY public.liquity_events_remove_manager_and_receiver_updated_testnet_v1.id;


--
-- Name: liquity_events_s_updated_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_s_updated_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_s_updated_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_s_updated_id_seq OWNED BY public.liquity_events_s_updated.id;


--
-- Name: liquity_events_s_updated_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_s_updated_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    s public.hugeint NOT NULL,
    scale public.hugeint NOT NULL
);


--
-- Name: liquity_events_s_updated_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_s_updated_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_s_updated_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_s_updated_testnet_v1_id_seq OWNED BY public.liquity_events_s_updated_testnet_v1.id;


--
-- Name: liquity_events_scale_updated_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_scale_updated_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_scale_updated_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_scale_updated_id_seq OWNED BY public.liquity_events_scale_updated.id;


--
-- Name: liquity_events_scale_updated_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_scale_updated_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    current_scale public.hugeint NOT NULL
);


--
-- Name: liquity_events_scale_updated_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_scale_updated_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_scale_updated_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_scale_updated_testnet_v1_id_seq OWNED BY public.liquity_events_scale_updated_testnet_v1.id;


--
-- Name: liquity_events_shut_down_from_oracle_failure_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_shut_down_from_oracle_failure_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_shut_down_from_oracle_failure_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_shut_down_from_oracle_failure_id_seq OWNED BY public.liquity_events_shut_down_from_oracle_failure.id;


--
-- Name: liquity_events_shut_down_from_oracle_failure_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_shut_down_from_oracle_failure_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    failed_oracle_addr public.address NOT NULL
);


--
-- Name: liquity_events_shut_down_from_oracle_failure_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_shut_down_from_oracle_failure_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_shut_down_from_oracle_failure_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_shut_down_from_oracle_failure_testnet_v1_id_seq OWNED BY public.liquity_events_shut_down_from_oracle_failure_testnet_v1.id;


--
-- Name: liquity_events_sorted_troves_address_changed_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_sorted_troves_address_changed_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_sorted_troves_address_changed_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_sorted_troves_address_changed_id_seq OWNED BY public.liquity_events_sorted_troves_address_changed.id;


--
-- Name: liquity_events_sorted_troves_address_changed_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_sorted_troves_address_changed_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    sorted_troves_address public.address NOT NULL
);


--
-- Name: liquity_events_sorted_troves_address_changed_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_sorted_troves_address_changed_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_sorted_troves_address_changed_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_sorted_troves_address_changed_testnet_v1_id_seq OWNED BY public.liquity_events_sorted_troves_address_changed_testnet_v1.id;


--
-- Name: liquity_events_stability_pool_address_added_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_stability_pool_address_added_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_stability_pool_address_added_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_stability_pool_address_added_id_seq OWNED BY public.liquity_events_stability_pool_address_added.id;


--
-- Name: liquity_events_stability_pool_address_added_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_stability_pool_address_added_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    new_stability_pool_address public.address NOT NULL
);


--
-- Name: liquity_events_stability_pool_address_added_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_stability_pool_address_added_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_stability_pool_address_added_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_stability_pool_address_added_testnet_v1_id_seq OWNED BY public.liquity_events_stability_pool_address_added_testnet_v1.id;


--
-- Name: liquity_events_stability_pool_address_changed_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_stability_pool_address_changed_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_stability_pool_address_changed_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_stability_pool_address_changed_id_seq OWNED BY public.liquity_events_stability_pool_address_changed.id;


--
-- Name: liquity_events_stability_pool_address_changed_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_stability_pool_address_changed_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    stability_pool_address public.address NOT NULL
);


--
-- Name: liquity_events_stability_pool_address_changed_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_stability_pool_address_changed_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_stability_pool_address_changed_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_stability_pool_address_changed_testnet_v1_id_seq OWNED BY public.liquity_events_stability_pool_address_changed_testnet_v1.id;


--
-- Name: liquity_events_stability_pool_bold_balance_updated_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_stability_pool_bold_balance_updated_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_stability_pool_bold_balance_updated_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_stability_pool_bold_balance_updated_id_seq OWNED BY public.liquity_events_stability_pool_bold_balance_updated.id;


--
-- Name: liquity_events_stability_pool_bold_balance_updated_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_stability_pool_bold_balance_updated_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    new_balance public.hugeint NOT NULL
);


--
-- Name: liquity_events_stability_pool_bold_balance_updated_testn_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_stability_pool_bold_balance_updated_testn_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_stability_pool_bold_balance_updated_testn_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_stability_pool_bold_balance_updated_testn_id_seq OWNED BY public.liquity_events_stability_pool_bold_balance_updated_testnet_v1.id;


--
-- Name: liquity_events_stability_pool_coll_balance_updated_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_stability_pool_coll_balance_updated_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_stability_pool_coll_balance_updated_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_stability_pool_coll_balance_updated_id_seq OWNED BY public.liquity_events_stability_pool_coll_balance_updated.id;


--
-- Name: liquity_events_stability_pool_coll_balance_updated_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_stability_pool_coll_balance_updated_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    new_balance public.hugeint NOT NULL
);


--
-- Name: liquity_events_stability_pool_coll_balance_updated_testn_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_stability_pool_coll_balance_updated_testn_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_stability_pool_coll_balance_updated_testn_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_stability_pool_coll_balance_updated_testn_id_seq OWNED BY public.liquity_events_stability_pool_coll_balance_updated_testnet_v1.id;


--
-- Name: liquity_events_stock_market_word_updated; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_stock_market_word_updated (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    block_timestamp timestamp without time zone NOT NULL,
    emitter_addr public.address NOT NULL,
    word public.hugeint NOT NULL
);


--
-- Name: liquity_events_stock_market_word_updated_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_stock_market_word_updated_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_stock_market_word_updated_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_stock_market_word_updated_id_seq OWNED BY public.liquity_events_stock_market_word_updated.id;


--
-- Name: liquity_events_storage_wiped_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_storage_wiped_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_storage_wiped_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_storage_wiped_id_seq OWNED BY public.liquity_events_storage_wiped.id;


--
-- Name: liquity_events_trove_manager_address_added_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_trove_manager_address_added_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_trove_manager_address_added_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_trove_manager_address_added_id_seq OWNED BY public.liquity_events_trove_manager_address_added.id;


--
-- Name: liquity_events_trove_manager_address_added_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_trove_manager_address_added_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    new_trove_manager_address public.address NOT NULL
);


--
-- Name: liquity_events_trove_manager_address_added_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_trove_manager_address_added_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_trove_manager_address_added_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_trove_manager_address_added_testnet_v1_id_seq OWNED BY public.liquity_events_trove_manager_address_added_testnet_v1.id;


--
-- Name: liquity_events_trove_manager_address_changed_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_trove_manager_address_changed_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_trove_manager_address_changed_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_trove_manager_address_changed_id_seq OWNED BY public.liquity_events_trove_manager_address_changed.id;


--
-- Name: liquity_events_trove_manager_address_changed_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_trove_manager_address_changed_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    new_trove_manager_address public.address NOT NULL
);


--
-- Name: liquity_events_trove_manager_address_changed_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_trove_manager_address_changed_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_trove_manager_address_changed_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_trove_manager_address_changed_testnet_v1_id_seq OWNED BY public.liquity_events_trove_manager_address_changed_testnet_v1.id;


--
-- Name: liquity_events_trove_nft_address_changed_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_trove_nft_address_changed_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_trove_nft_address_changed_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_trove_nft_address_changed_id_seq OWNED BY public.liquity_events_trove_nft_address_changed.id;


--
-- Name: liquity_events_trove_nft_address_changed_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_trove_nft_address_changed_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    new_trove_nft_address public.address NOT NULL
);


--
-- Name: liquity_events_trove_nft_address_changed_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_trove_nft_address_changed_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_trove_nft_address_changed_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_trove_nft_address_changed_testnet_v1_id_seq OWNED BY public.liquity_events_trove_nft_address_changed_testnet_v1.id;


--
-- Name: liquity_events_trove_nft_approval_for_all_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_trove_nft_approval_for_all_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_trove_nft_approval_for_all_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_trove_nft_approval_for_all_id_seq OWNED BY public.liquity_events_trove_nft_approval_for_all.id;


--
-- Name: liquity_events_trove_nft_approval_for_all_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_trove_nft_approval_for_all_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    owner public.address NOT NULL,
    operator public.address NOT NULL,
    approved boolean NOT NULL
);


--
-- Name: liquity_events_trove_nft_approval_for_all_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_trove_nft_approval_for_all_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_trove_nft_approval_for_all_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_trove_nft_approval_for_all_testnet_v1_id_seq OWNED BY public.liquity_events_trove_nft_approval_for_all_testnet_v1.id;


--
-- Name: liquity_events_trove_nft_approval_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_trove_nft_approval_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_trove_nft_approval_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_trove_nft_approval_id_seq OWNED BY public.liquity_events_trove_nft_approval.id;


--
-- Name: liquity_events_trove_nft_approval_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_trove_nft_approval_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    owner public.address NOT NULL,
    approved public.address NOT NULL,
    token_id public.hugeint NOT NULL
);


--
-- Name: liquity_events_trove_nft_approval_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_trove_nft_approval_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_trove_nft_approval_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_trove_nft_approval_testnet_v1_id_seq OWNED BY public.liquity_events_trove_nft_approval_testnet_v1.id;


--
-- Name: liquity_events_trove_nft_transfer_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_trove_nft_transfer_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_trove_nft_transfer_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_trove_nft_transfer_id_seq OWNED BY public.liquity_events_trove_nft_transfer.id;


--
-- Name: liquity_events_trove_nft_transfer_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_trove_nft_transfer_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    from_address public.address NOT NULL,
    to_address public.address NOT NULL,
    token_id public.hugeint NOT NULL
);


--
-- Name: liquity_events_trove_nft_transfer_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_trove_nft_transfer_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_trove_nft_transfer_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_trove_nft_transfer_testnet_v1_id_seq OWNED BY public.liquity_events_trove_nft_transfer_testnet_v1.id;


--
-- Name: liquity_events_trove_operation_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_trove_operation_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_trove_operation_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_trove_operation_id_seq OWNED BY public.liquity_events_trove_operation.id;


--
-- Name: liquity_events_trove_operation_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_trove_operation_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    trove_id public.hugeint NOT NULL,
    operation integer NOT NULL,
    annual_interest_rate public.hugeint NOT NULL,
    debt_increase_from_redist public.hugeint NOT NULL,
    debt_increase_from_upfront_fee public.hugeint NOT NULL,
    debt_change_from_operation public.hugeint NOT NULL,
    coll_increase_from_redist public.hugeint NOT NULL,
    coll_change_from_operation public.hugeint NOT NULL
);


--
-- Name: liquity_events_trove_operation_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_trove_operation_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_trove_operation_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_trove_operation_testnet_v1_id_seq OWNED BY public.liquity_events_trove_operation_testnet_v1.id;


--
-- Name: liquity_events_trove_updated_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_trove_updated_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_trove_updated_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_trove_updated_id_seq OWNED BY public.liquity_events_trove_updated.id;


--
-- Name: liquity_events_trove_updated_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_trove_updated_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    trove_id public.hugeint NOT NULL,
    debt public.hugeint NOT NULL,
    coll public.hugeint NOT NULL,
    stake public.hugeint NOT NULL,
    annual_interest_rate public.hugeint NOT NULL,
    snapshot_of_total_coll_redist public.hugeint NOT NULL,
    snapshot_of_total_debt_redist public.hugeint NOT NULL
);


--
-- Name: liquity_events_trove_updated_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_trove_updated_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_trove_updated_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_trove_updated_testnet_v1_id_seq OWNED BY public.liquity_events_trove_updated_testnet_v1.id;


--
-- Name: liquity_events_upgraded_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_upgraded_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_upgraded_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_upgraded_id_seq OWNED BY public.liquity_events_upgraded.id;


--
-- Name: liquity_events_weth_address_changed_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_weth_address_changed_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_weth_address_changed_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_weth_address_changed_id_seq OWNED BY public.liquity_events_weth_address_changed.id;


--
-- Name: liquity_events_weth_address_changed_testnet_v1; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.liquity_events_weth_address_changed_testnet_v1 (
    id integer NOT NULL,
    created_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    block_hash public.hash NOT NULL,
    transaction_hash public.hash NOT NULL,
    block_number integer NOT NULL,
    emitter_addr public.address NOT NULL,
    weth_address public.address NOT NULL
);


--
-- Name: liquity_events_weth_address_changed_testnet_v1_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.liquity_events_weth_address_changed_testnet_v1_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: liquity_events_weth_address_changed_testnet_v1_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.liquity_events_weth_address_changed_testnet_v1_id_seq OWNED BY public.liquity_events_weth_address_changed_testnet_v1.id;


--
-- Name: yearn_events_approval_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.yearn_events_approval_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: yearn_events_approval_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.yearn_events_approval_id_seq OWNED BY public.yearn_events_approval.id;


--
-- Name: yearn_events_debt_purchased_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.yearn_events_debt_purchased_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: yearn_events_debt_purchased_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.yearn_events_debt_purchased_id_seq OWNED BY public.yearn_events_debt_purchased.id;


--
-- Name: yearn_events_debt_updated_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.yearn_events_debt_updated_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: yearn_events_debt_updated_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.yearn_events_debt_updated_id_seq OWNED BY public.yearn_events_debt_updated.id;


--
-- Name: yearn_events_deposit_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.yearn_events_deposit_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: yearn_events_deposit_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.yearn_events_deposit_id_seq OWNED BY public.yearn_events_deposit.id;


--
-- Name: yearn_events_factory_shutdown_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.yearn_events_factory_shutdown_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: yearn_events_factory_shutdown_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.yearn_events_factory_shutdown_id_seq OWNED BY public.yearn_events_factory_shutdown.id;


--
-- Name: yearn_events_governance_transferred_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.yearn_events_governance_transferred_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: yearn_events_governance_transferred_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.yearn_events_governance_transferred_id_seq OWNED BY public.yearn_events_governance_transferred.id;


--
-- Name: yearn_events_new_vault_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.yearn_events_new_vault_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: yearn_events_new_vault_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.yearn_events_new_vault_id_seq OWNED BY public.yearn_events_new_vault.id;


--
-- Name: yearn_events_removed_custom_protocol_fee_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.yearn_events_removed_custom_protocol_fee_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: yearn_events_removed_custom_protocol_fee_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.yearn_events_removed_custom_protocol_fee_id_seq OWNED BY public.yearn_events_removed_custom_protocol_fee.id;


--
-- Name: yearn_events_role_set_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.yearn_events_role_set_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: yearn_events_role_set_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.yearn_events_role_set_id_seq OWNED BY public.yearn_events_role_set.id;


--
-- Name: yearn_events_shutdown_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.yearn_events_shutdown_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: yearn_events_shutdown_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.yearn_events_shutdown_id_seq OWNED BY public.yearn_events_shutdown.id;


--
-- Name: yearn_events_strategy_changed_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.yearn_events_strategy_changed_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: yearn_events_strategy_changed_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.yearn_events_strategy_changed_id_seq OWNED BY public.yearn_events_strategy_changed.id;


--
-- Name: yearn_events_strategy_reported_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.yearn_events_strategy_reported_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: yearn_events_strategy_reported_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.yearn_events_strategy_reported_id_seq OWNED BY public.yearn_events_strategy_reported.id;


--
-- Name: yearn_events_transfer_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.yearn_events_transfer_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: yearn_events_transfer_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.yearn_events_transfer_id_seq OWNED BY public.yearn_events_transfer.id;


--
-- Name: yearn_events_update_accountant_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.yearn_events_update_accountant_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: yearn_events_update_accountant_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.yearn_events_update_accountant_id_seq OWNED BY public.yearn_events_update_accountant.id;


--
-- Name: yearn_events_update_auto_allocate_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.yearn_events_update_auto_allocate_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: yearn_events_update_auto_allocate_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.yearn_events_update_auto_allocate_id_seq OWNED BY public.yearn_events_update_auto_allocate.id;


--
-- Name: yearn_events_update_custom_protocol_fee_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.yearn_events_update_custom_protocol_fee_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: yearn_events_update_custom_protocol_fee_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.yearn_events_update_custom_protocol_fee_id_seq OWNED BY public.yearn_events_update_custom_protocol_fee.id;


--
-- Name: yearn_events_update_default_queue_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.yearn_events_update_default_queue_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: yearn_events_update_default_queue_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.yearn_events_update_default_queue_id_seq OWNED BY public.yearn_events_update_default_queue.id;


--
-- Name: yearn_events_update_deposit_hook_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.yearn_events_update_deposit_hook_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: yearn_events_update_deposit_hook_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.yearn_events_update_deposit_hook_id_seq OWNED BY public.yearn_events_update_deposit_hook.id;


--
-- Name: yearn_events_update_deposit_limit_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.yearn_events_update_deposit_limit_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: yearn_events_update_deposit_limit_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.yearn_events_update_deposit_limit_id_seq OWNED BY public.yearn_events_update_deposit_limit.id;


--
-- Name: yearn_events_update_future_role_manager_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.yearn_events_update_future_role_manager_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: yearn_events_update_future_role_manager_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.yearn_events_update_future_role_manager_id_seq OWNED BY public.yearn_events_update_future_role_manager.id;


--
-- Name: yearn_events_update_minimum_total_idle_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.yearn_events_update_minimum_total_idle_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: yearn_events_update_minimum_total_idle_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.yearn_events_update_minimum_total_idle_id_seq OWNED BY public.yearn_events_update_minimum_total_idle.id;


--
-- Name: yearn_events_update_paused_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.yearn_events_update_paused_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: yearn_events_update_paused_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.yearn_events_update_paused_id_seq OWNED BY public.yearn_events_update_paused.id;


--
-- Name: yearn_events_update_pending_governance_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.yearn_events_update_pending_governance_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: yearn_events_update_pending_governance_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.yearn_events_update_pending_governance_id_seq OWNED BY public.yearn_events_update_pending_governance.id;


--
-- Name: yearn_events_update_profit_max_unlock_time_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.yearn_events_update_profit_max_unlock_time_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: yearn_events_update_profit_max_unlock_time_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.yearn_events_update_profit_max_unlock_time_id_seq OWNED BY public.yearn_events_update_profit_max_unlock_time.id;


--
-- Name: yearn_events_update_protocol_fee_bps_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.yearn_events_update_protocol_fee_bps_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: yearn_events_update_protocol_fee_bps_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.yearn_events_update_protocol_fee_bps_id_seq OWNED BY public.yearn_events_update_protocol_fee_bps.id;


--
-- Name: yearn_events_update_protocol_fee_recipient_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.yearn_events_update_protocol_fee_recipient_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: yearn_events_update_protocol_fee_recipient_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.yearn_events_update_protocol_fee_recipient_id_seq OWNED BY public.yearn_events_update_protocol_fee_recipient.id;


--
-- Name: yearn_events_update_role_manager_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.yearn_events_update_role_manager_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: yearn_events_update_role_manager_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.yearn_events_update_role_manager_id_seq OWNED BY public.yearn_events_update_role_manager.id;


--
-- Name: yearn_events_update_transfer_hook_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.yearn_events_update_transfer_hook_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: yearn_events_update_transfer_hook_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.yearn_events_update_transfer_hook_id_seq OWNED BY public.yearn_events_update_transfer_hook.id;


--
-- Name: yearn_events_update_use_default_queue_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.yearn_events_update_use_default_queue_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: yearn_events_update_use_default_queue_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.yearn_events_update_use_default_queue_id_seq OWNED BY public.yearn_events_update_use_default_queue.id;


--
-- Name: yearn_events_update_withdraw_hook_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.yearn_events_update_withdraw_hook_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: yearn_events_update_withdraw_hook_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.yearn_events_update_withdraw_hook_id_seq OWNED BY public.yearn_events_update_withdraw_hook.id;


--
-- Name: yearn_events_updated_max_debt_for_strategy_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.yearn_events_updated_max_debt_for_strategy_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: yearn_events_updated_max_debt_for_strategy_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.yearn_events_updated_max_debt_for_strategy_id_seq OWNED BY public.yearn_events_updated_max_debt_for_strategy.id;


--
-- Name: yearn_events_withdraw_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.yearn_events_withdraw_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: yearn_events_withdraw_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.yearn_events_withdraw_id_seq OWNED BY public.yearn_events_withdraw.id;


--
-- Name: accounts_executed_transactions_1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.accounts_executed_transactions_1 ALTER COLUMN id SET DEFAULT nextval('public.accounts_executed_transactions_1_id_seq'::regclass);


--
-- Name: accounts_executed_transactions_2 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.accounts_executed_transactions_2 ALTER COLUMN id SET DEFAULT nextval('public.accounts_executed_transactions_2_id_seq'::regclass);


--
-- Name: accounts_secrets_1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.accounts_secrets_1 ALTER COLUMN id SET DEFAULT nextval('public.accounts_secrets_1_id_seq'::regclass);


--
-- Name: accounts_secrets_2 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.accounts_secrets_2 ALTER COLUMN id SET DEFAULT nextval('public.accounts_secrets_2_id_seq'::regclass);


--
-- Name: accounts_secrets_nonces_1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.accounts_secrets_nonces_1 ALTER COLUMN id SET DEFAULT nextval('public.accounts_secrets_nonces_1_id_seq'::regclass);


--
-- Name: accounts_secrets_nonces_2 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.accounts_secrets_nonces_2 ALTER COLUMN id SET DEFAULT nextval('public.accounts_secrets_nonces_2_id_seq'::regclass);


--
-- Name: accounts_sender_keys_1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.accounts_sender_keys_1 ALTER COLUMN id SET DEFAULT nextval('public.accounts_sender_keys_1_id_seq'::regclass);


--
-- Name: florin_apr_recorded_1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.florin_apr_recorded_1 ALTER COLUMN id SET DEFAULT nextval('public.florin_apr_recorded_1_id_seq'::regclass);


--
-- Name: florin_faucet_amounts_sent_1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.florin_faucet_amounts_sent_1 ALTER COLUMN id SET DEFAULT nextval('public.florin_faucet_amounts_sent_1_id_seq'::regclass);


--
-- Name: florin_ingestor_checkpointing_1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.florin_ingestor_checkpointing_1 ALTER COLUMN id SET DEFAULT nextval('public.florin_ingestor_checkpointing_1_id_seq'::regclass);


--
-- Name: florin_ingestor_checkpointing_1_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.florin_ingestor_checkpointing_1_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.florin_ingestor_checkpointing_1_testnet_v1_id_seq'::regclass);


--
-- Name: florin_questions_and_answers_question_1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.florin_questions_and_answers_question_1 ALTER COLUMN id SET DEFAULT nextval('public.florin_questions_and_answers_question_1_id_seq'::regclass);


--
-- Name: liquidator_bot_liquidation_1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquidator_bot_liquidation_1 ALTER COLUMN id SET DEFAULT nextval('public.liquidator_bot_liquidation_1_id_seq'::regclass);


--
-- Name: liquidator_position_update_log_1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquidator_position_update_log_1 ALTER COLUMN id SET DEFAULT nextval('public.liquidator_position_update_log_1_id_seq'::regclass);


--
-- Name: liquity_events_active_pool_address_added id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_active_pool_address_added ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_active_pool_address_added_id_seq'::regclass);


--
-- Name: liquity_events_active_pool_address_added_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_active_pool_address_added_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_active_pool_address_added_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_active_pool_address_changed id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_active_pool_address_changed ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_active_pool_address_changed_id_seq'::regclass);


--
-- Name: liquity_events_active_pool_address_changed_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_active_pool_address_changed_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_active_pool_address_changed_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_active_pool_bold_debt_updated id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_active_pool_bold_debt_updated ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_active_pool_bold_debt_updated_id_seq'::regclass);


--
-- Name: liquity_events_active_pool_bold_debt_updated_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_active_pool_bold_debt_updated_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_active_pool_bold_debt_updated_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_active_pool_coll_balance_updated id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_active_pool_coll_balance_updated ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_active_pool_coll_balance_updated_id_seq'::regclass);


--
-- Name: liquity_events_active_pool_coll_balance_updated_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_active_pool_coll_balance_updated_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_active_pool_coll_balance_updated_testnet__id_seq'::regclass);


--
-- Name: liquity_events_add_manager_updated id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_add_manager_updated ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_add_manager_updated_id_seq'::regclass);


--
-- Name: liquity_events_add_manager_updated_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_add_manager_updated_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_add_manager_updated_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_b_updated id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_b_updated ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_b_updated_id_seq'::regclass);


--
-- Name: liquity_events_b_updated_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_b_updated_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_b_updated_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_base_rate_updated id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_base_rate_updated ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_base_rate_updated_id_seq'::regclass);


--
-- Name: liquity_events_base_rate_updated_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_base_rate_updated_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_base_rate_updated_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_batch_updated id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_batch_updated ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_batch_updated_id_seq'::regclass);


--
-- Name: liquity_events_batch_updated_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_batch_updated_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_batch_updated_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_batched_trove_updated id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_batched_trove_updated ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_batched_trove_updated_id_seq'::regclass);


--
-- Name: liquity_events_batched_trove_updated_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_batched_trove_updated_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_batched_trove_updated_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_bold_token_address_changed id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_bold_token_address_changed ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_bold_token_address_changed_id_seq'::regclass);


--
-- Name: liquity_events_bold_token_address_changed_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_bold_token_address_changed_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_bold_token_address_changed_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_bold_token_approval id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_bold_token_approval ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_bold_token_approval_id_seq'::regclass);


--
-- Name: liquity_events_bold_token_approval_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_bold_token_approval_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_bold_token_approval_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_bold_token_transfer id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_bold_token_transfer ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_bold_token_transfer_id_seq'::regclass);


--
-- Name: liquity_events_bold_token_transfer_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_bold_token_transfer_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_bold_token_transfer_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_borrower_operations_address_added id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_borrower_operations_address_added ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_borrower_operations_address_added_id_seq'::regclass);


--
-- Name: liquity_events_borrower_operations_address_added_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_borrower_operations_address_added_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_borrower_operations_address_added_testnet_id_seq'::regclass);


--
-- Name: liquity_events_borrower_operations_address_changed id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_borrower_operations_address_changed ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_borrower_operations_address_changed_id_seq'::regclass);


--
-- Name: liquity_events_borrower_operations_address_changed_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_borrower_operations_address_changed_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_borrower_operations_address_changed_testn_id_seq'::regclass);


--
-- Name: liquity_events_coll_balance_updated id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_coll_balance_updated ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_coll_balance_updated_id_seq'::regclass);


--
-- Name: liquity_events_coll_balance_updated_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_coll_balance_updated_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_coll_balance_updated_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_coll_sent id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_coll_sent ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_coll_sent_id_seq'::regclass);


--
-- Name: liquity_events_coll_sent_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_coll_sent_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_coll_sent_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_coll_surplus_pool_address_changed id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_coll_surplus_pool_address_changed ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_coll_surplus_pool_address_changed_id_seq'::regclass);


--
-- Name: liquity_events_coll_surplus_pool_address_changed_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_coll_surplus_pool_address_changed_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_coll_surplus_pool_address_changed_testnet_id_seq'::regclass);


--
-- Name: liquity_events_coll_token_address_changed id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_coll_token_address_changed ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_coll_token_address_changed_id_seq'::regclass);


--
-- Name: liquity_events_coll_token_address_changed_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_coll_token_address_changed_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_coll_token_address_changed_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_collateral_registry_address_changed id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_collateral_registry_address_changed ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_collateral_registry_address_changed_id_seq'::regclass);


--
-- Name: liquity_events_collateral_registry_address_changed_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_collateral_registry_address_changed_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_collateral_registry_address_changed_testn_id_seq'::regclass);


--
-- Name: liquity_events_default_pool_address_changed id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_default_pool_address_changed ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_default_pool_address_changed_id_seq'::regclass);


--
-- Name: liquity_events_default_pool_address_changed_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_default_pool_address_changed_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_default_pool_address_changed_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_default_pool_bold_debt_updated id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_default_pool_bold_debt_updated ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_default_pool_bold_debt_updated_id_seq'::regclass);


--
-- Name: liquity_events_default_pool_bold_debt_updated_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_default_pool_bold_debt_updated_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_default_pool_bold_debt_updated_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_default_pool_coll_balance_updated id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_default_pool_coll_balance_updated ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_default_pool_coll_balance_updated_id_seq'::regclass);


--
-- Name: liquity_events_default_pool_coll_balance_updated_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_default_pool_coll_balance_updated_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_default_pool_coll_balance_updated_testnet_id_seq'::regclass);


--
-- Name: liquity_events_deposit_operation id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_deposit_operation ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_deposit_operation_id_seq'::regclass);


--
-- Name: liquity_events_deposit_operation_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_deposit_operation_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_deposit_operation_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_deposit_updated id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_deposit_updated ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_deposit_updated_id_seq'::regclass);


--
-- Name: liquity_events_deposit_updated_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_deposit_updated_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_deposit_updated_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_gas_pool_address_changed id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_gas_pool_address_changed ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_gas_pool_address_changed_id_seq'::regclass);


--
-- Name: liquity_events_gas_pool_address_changed_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_gas_pool_address_changed_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_gas_pool_address_changed_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_hint_helpers_address_changed id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_hint_helpers_address_changed ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_hint_helpers_address_changed_id_seq'::regclass);


--
-- Name: liquity_events_hint_helpers_address_changed_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_hint_helpers_address_changed_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_hint_helpers_address_changed_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_holiday_word_updated id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_holiday_word_updated ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_holiday_word_updated_id_seq'::regclass);


--
-- Name: liquity_events_interest_router_address_changed id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_interest_router_address_changed ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_interest_router_address_changed_id_seq'::regclass);


--
-- Name: liquity_events_interest_router_address_changed_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_interest_router_address_changed_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_interest_router_address_changed_testnet_v_id_seq'::regclass);


--
-- Name: liquity_events_last_fee_op_time_updated id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_last_fee_op_time_updated ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_last_fee_op_time_updated_id_seq'::regclass);


--
-- Name: liquity_events_last_fee_op_time_updated_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_last_fee_op_time_updated_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_last_fee_op_time_updated_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_last_good_price_updated id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_last_good_price_updated ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_last_good_price_updated_id_seq'::regclass);


--
-- Name: liquity_events_last_good_price_updated_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_last_good_price_updated_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_last_good_price_updated_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_liquidation id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_liquidation ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_liquidation_id_seq'::regclass);


--
-- Name: liquity_events_liquidation_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_liquidation_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_liquidation_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_metadata_nft_address_changed id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_metadata_nft_address_changed ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_metadata_nft_address_changed_id_seq'::regclass);


--
-- Name: liquity_events_metadata_nft_address_changed_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_metadata_nft_address_changed_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_metadata_nft_address_changed_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_multi_trove_getter_address_changed id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_multi_trove_getter_address_changed ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_multi_trove_getter_address_changed_id_seq'::regclass);


--
-- Name: liquity_events_multi_trove_getter_address_changed_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_multi_trove_getter_address_changed_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_multi_trove_getter_address_changed_testne_id_seq'::regclass);


--
-- Name: liquity_events_operation_cancelled id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_operation_cancelled ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_operation_cancelled_id_seq'::regclass);


--
-- Name: liquity_events_operation_executed id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_operation_executed ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_operation_executed_id_seq'::regclass);


--
-- Name: liquity_events_operation_queued id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_operation_queued ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_operation_queued_id_seq'::regclass);


--
-- Name: liquity_events_ownership_transferred id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_ownership_transferred ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_ownership_transferred_id_seq'::regclass);


--
-- Name: liquity_events_ownership_transferred_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_ownership_transferred_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_ownership_transferred_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_p_updated id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_p_updated ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_p_updated_id_seq'::regclass);


--
-- Name: liquity_events_p_updated_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_p_updated_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_p_updated_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_price_feed_address_changed id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_price_feed_address_changed ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_price_feed_address_changed_id_seq'::regclass);


--
-- Name: liquity_events_price_feed_address_changed_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_price_feed_address_changed_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_price_feed_address_changed_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_redemption id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_redemption ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_redemption_id_seq'::regclass);


--
-- Name: liquity_events_redemption_fee_paid_to_trove id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_redemption_fee_paid_to_trove ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_redemption_fee_paid_to_trove_id_seq'::regclass);


--
-- Name: liquity_events_redemption_fee_paid_to_trove_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_redemption_fee_paid_to_trove_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_redemption_fee_paid_to_trove_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_redemption_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_redemption_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_redemption_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_remove_manager_and_receiver_updated id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_remove_manager_and_receiver_updated ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_remove_manager_and_receiver_updated_id_seq'::regclass);


--
-- Name: liquity_events_remove_manager_and_receiver_updated_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_remove_manager_and_receiver_updated_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_remove_manager_and_receiver_updated_testn_id_seq'::regclass);


--
-- Name: liquity_events_s_updated id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_s_updated ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_s_updated_id_seq'::regclass);


--
-- Name: liquity_events_s_updated_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_s_updated_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_s_updated_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_scale_updated id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_scale_updated ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_scale_updated_id_seq'::regclass);


--
-- Name: liquity_events_scale_updated_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_scale_updated_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_scale_updated_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_shut_down_from_oracle_failure id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_shut_down_from_oracle_failure ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_shut_down_from_oracle_failure_id_seq'::regclass);


--
-- Name: liquity_events_shut_down_from_oracle_failure_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_shut_down_from_oracle_failure_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_shut_down_from_oracle_failure_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_sorted_troves_address_changed id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_sorted_troves_address_changed ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_sorted_troves_address_changed_id_seq'::regclass);


--
-- Name: liquity_events_sorted_troves_address_changed_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_sorted_troves_address_changed_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_sorted_troves_address_changed_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_stability_pool_address_added id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_stability_pool_address_added ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_stability_pool_address_added_id_seq'::regclass);


--
-- Name: liquity_events_stability_pool_address_added_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_stability_pool_address_added_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_stability_pool_address_added_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_stability_pool_address_changed id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_stability_pool_address_changed ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_stability_pool_address_changed_id_seq'::regclass);


--
-- Name: liquity_events_stability_pool_address_changed_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_stability_pool_address_changed_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_stability_pool_address_changed_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_stability_pool_bold_balance_updated id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_stability_pool_bold_balance_updated ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_stability_pool_bold_balance_updated_id_seq'::regclass);


--
-- Name: liquity_events_stability_pool_bold_balance_updated_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_stability_pool_bold_balance_updated_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_stability_pool_bold_balance_updated_testn_id_seq'::regclass);


--
-- Name: liquity_events_stability_pool_coll_balance_updated id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_stability_pool_coll_balance_updated ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_stability_pool_coll_balance_updated_id_seq'::regclass);


--
-- Name: liquity_events_stability_pool_coll_balance_updated_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_stability_pool_coll_balance_updated_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_stability_pool_coll_balance_updated_testn_id_seq'::regclass);


--
-- Name: liquity_events_stock_market_word_updated id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_stock_market_word_updated ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_stock_market_word_updated_id_seq'::regclass);


--
-- Name: liquity_events_storage_wiped id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_storage_wiped ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_storage_wiped_id_seq'::regclass);


--
-- Name: liquity_events_trove_manager_address_added id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_trove_manager_address_added ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_trove_manager_address_added_id_seq'::regclass);


--
-- Name: liquity_events_trove_manager_address_added_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_trove_manager_address_added_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_trove_manager_address_added_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_trove_manager_address_changed id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_trove_manager_address_changed ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_trove_manager_address_changed_id_seq'::regclass);


--
-- Name: liquity_events_trove_manager_address_changed_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_trove_manager_address_changed_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_trove_manager_address_changed_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_trove_nft_address_changed id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_trove_nft_address_changed ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_trove_nft_address_changed_id_seq'::regclass);


--
-- Name: liquity_events_trove_nft_address_changed_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_trove_nft_address_changed_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_trove_nft_address_changed_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_trove_nft_approval id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_trove_nft_approval ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_trove_nft_approval_id_seq'::regclass);


--
-- Name: liquity_events_trove_nft_approval_for_all id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_trove_nft_approval_for_all ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_trove_nft_approval_for_all_id_seq'::regclass);


--
-- Name: liquity_events_trove_nft_approval_for_all_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_trove_nft_approval_for_all_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_trove_nft_approval_for_all_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_trove_nft_approval_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_trove_nft_approval_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_trove_nft_approval_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_trove_nft_transfer id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_trove_nft_transfer ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_trove_nft_transfer_id_seq'::regclass);


--
-- Name: liquity_events_trove_nft_transfer_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_trove_nft_transfer_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_trove_nft_transfer_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_trove_operation id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_trove_operation ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_trove_operation_id_seq'::regclass);


--
-- Name: liquity_events_trove_operation_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_trove_operation_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_trove_operation_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_trove_updated id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_trove_updated ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_trove_updated_id_seq'::regclass);


--
-- Name: liquity_events_trove_updated_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_trove_updated_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_trove_updated_testnet_v1_id_seq'::regclass);


--
-- Name: liquity_events_upgraded id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_upgraded ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_upgraded_id_seq'::regclass);


--
-- Name: liquity_events_weth_address_changed id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_weth_address_changed ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_weth_address_changed_id_seq'::regclass);


--
-- Name: liquity_events_weth_address_changed_testnet_v1 id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_weth_address_changed_testnet_v1 ALTER COLUMN id SET DEFAULT nextval('public.liquity_events_weth_address_changed_testnet_v1_id_seq'::regclass);


--
-- Name: yearn_events_approval id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_approval ALTER COLUMN id SET DEFAULT nextval('public.yearn_events_approval_id_seq'::regclass);


--
-- Name: yearn_events_debt_purchased id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_debt_purchased ALTER COLUMN id SET DEFAULT nextval('public.yearn_events_debt_purchased_id_seq'::regclass);


--
-- Name: yearn_events_debt_updated id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_debt_updated ALTER COLUMN id SET DEFAULT nextval('public.yearn_events_debt_updated_id_seq'::regclass);


--
-- Name: yearn_events_deposit id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_deposit ALTER COLUMN id SET DEFAULT nextval('public.yearn_events_deposit_id_seq'::regclass);


--
-- Name: yearn_events_factory_shutdown id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_factory_shutdown ALTER COLUMN id SET DEFAULT nextval('public.yearn_events_factory_shutdown_id_seq'::regclass);


--
-- Name: yearn_events_governance_transferred id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_governance_transferred ALTER COLUMN id SET DEFAULT nextval('public.yearn_events_governance_transferred_id_seq'::regclass);


--
-- Name: yearn_events_new_vault id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_new_vault ALTER COLUMN id SET DEFAULT nextval('public.yearn_events_new_vault_id_seq'::regclass);


--
-- Name: yearn_events_removed_custom_protocol_fee id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_removed_custom_protocol_fee ALTER COLUMN id SET DEFAULT nextval('public.yearn_events_removed_custom_protocol_fee_id_seq'::regclass);


--
-- Name: yearn_events_role_set id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_role_set ALTER COLUMN id SET DEFAULT nextval('public.yearn_events_role_set_id_seq'::regclass);


--
-- Name: yearn_events_shutdown id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_shutdown ALTER COLUMN id SET DEFAULT nextval('public.yearn_events_shutdown_id_seq'::regclass);


--
-- Name: yearn_events_strategy_changed id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_strategy_changed ALTER COLUMN id SET DEFAULT nextval('public.yearn_events_strategy_changed_id_seq'::regclass);


--
-- Name: yearn_events_strategy_reported id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_strategy_reported ALTER COLUMN id SET DEFAULT nextval('public.yearn_events_strategy_reported_id_seq'::regclass);


--
-- Name: yearn_events_transfer id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_transfer ALTER COLUMN id SET DEFAULT nextval('public.yearn_events_transfer_id_seq'::regclass);


--
-- Name: yearn_events_update_accountant id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_update_accountant ALTER COLUMN id SET DEFAULT nextval('public.yearn_events_update_accountant_id_seq'::regclass);


--
-- Name: yearn_events_update_auto_allocate id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_update_auto_allocate ALTER COLUMN id SET DEFAULT nextval('public.yearn_events_update_auto_allocate_id_seq'::regclass);


--
-- Name: yearn_events_update_custom_protocol_fee id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_update_custom_protocol_fee ALTER COLUMN id SET DEFAULT nextval('public.yearn_events_update_custom_protocol_fee_id_seq'::regclass);


--
-- Name: yearn_events_update_default_queue id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_update_default_queue ALTER COLUMN id SET DEFAULT nextval('public.yearn_events_update_default_queue_id_seq'::regclass);


--
-- Name: yearn_events_update_deposit_hook id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_update_deposit_hook ALTER COLUMN id SET DEFAULT nextval('public.yearn_events_update_deposit_hook_id_seq'::regclass);


--
-- Name: yearn_events_update_deposit_limit id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_update_deposit_limit ALTER COLUMN id SET DEFAULT nextval('public.yearn_events_update_deposit_limit_id_seq'::regclass);


--
-- Name: yearn_events_update_future_role_manager id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_update_future_role_manager ALTER COLUMN id SET DEFAULT nextval('public.yearn_events_update_future_role_manager_id_seq'::regclass);


--
-- Name: yearn_events_update_minimum_total_idle id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_update_minimum_total_idle ALTER COLUMN id SET DEFAULT nextval('public.yearn_events_update_minimum_total_idle_id_seq'::regclass);


--
-- Name: yearn_events_update_paused id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_update_paused ALTER COLUMN id SET DEFAULT nextval('public.yearn_events_update_paused_id_seq'::regclass);


--
-- Name: yearn_events_update_pending_governance id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_update_pending_governance ALTER COLUMN id SET DEFAULT nextval('public.yearn_events_update_pending_governance_id_seq'::regclass);


--
-- Name: yearn_events_update_profit_max_unlock_time id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_update_profit_max_unlock_time ALTER COLUMN id SET DEFAULT nextval('public.yearn_events_update_profit_max_unlock_time_id_seq'::regclass);


--
-- Name: yearn_events_update_protocol_fee_bps id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_update_protocol_fee_bps ALTER COLUMN id SET DEFAULT nextval('public.yearn_events_update_protocol_fee_bps_id_seq'::regclass);


--
-- Name: yearn_events_update_protocol_fee_recipient id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_update_protocol_fee_recipient ALTER COLUMN id SET DEFAULT nextval('public.yearn_events_update_protocol_fee_recipient_id_seq'::regclass);


--
-- Name: yearn_events_update_role_manager id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_update_role_manager ALTER COLUMN id SET DEFAULT nextval('public.yearn_events_update_role_manager_id_seq'::regclass);


--
-- Name: yearn_events_update_transfer_hook id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_update_transfer_hook ALTER COLUMN id SET DEFAULT nextval('public.yearn_events_update_transfer_hook_id_seq'::regclass);


--
-- Name: yearn_events_update_use_default_queue id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_update_use_default_queue ALTER COLUMN id SET DEFAULT nextval('public.yearn_events_update_use_default_queue_id_seq'::regclass);


--
-- Name: yearn_events_update_withdraw_hook id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_update_withdraw_hook ALTER COLUMN id SET DEFAULT nextval('public.yearn_events_update_withdraw_hook_id_seq'::regclass);


--
-- Name: yearn_events_updated_max_debt_for_strategy id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_updated_max_debt_for_strategy ALTER COLUMN id SET DEFAULT nextval('public.yearn_events_updated_max_debt_for_strategy_id_seq'::regclass);


--
-- Name: yearn_events_withdraw id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_withdraw ALTER COLUMN id SET DEFAULT nextval('public.yearn_events_withdraw_id_seq'::regclass);


--
-- Name: accounts_executed_transactions_1 accounts_executed_transactions_1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.accounts_executed_transactions_1
    ADD CONSTRAINT accounts_executed_transactions_1_pkey PRIMARY KEY (id);


--
-- Name: accounts_executed_transactions_1 accounts_executed_transactions_1_transaction_hash_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.accounts_executed_transactions_1
    ADD CONSTRAINT accounts_executed_transactions_1_transaction_hash_key UNIQUE (transaction_hash);


--
-- Name: accounts_executed_transactions_2 accounts_executed_transactions_2_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.accounts_executed_transactions_2
    ADD CONSTRAINT accounts_executed_transactions_2_pkey PRIMARY KEY (id);


--
-- Name: accounts_migrations accounts_migrations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.accounts_migrations
    ADD CONSTRAINT accounts_migrations_pkey PRIMARY KEY (version);


--
-- Name: accounts_secrets_1 accounts_secrets_1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.accounts_secrets_1
    ADD CONSTRAINT accounts_secrets_1_pkey PRIMARY KEY (id);


--
-- Name: accounts_secrets_2 accounts_secrets_2_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.accounts_secrets_2
    ADD CONSTRAINT accounts_secrets_2_pkey PRIMARY KEY (id);


--
-- Name: accounts_secrets_nonces_1 accounts_secrets_nonces_1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.accounts_secrets_nonces_1
    ADD CONSTRAINT accounts_secrets_nonces_1_pkey PRIMARY KEY (id);


--
-- Name: accounts_secrets_nonces_2 accounts_secrets_nonces_2_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.accounts_secrets_nonces_2
    ADD CONSTRAINT accounts_secrets_nonces_2_pkey PRIMARY KEY (id);


--
-- Name: accounts_sender_keys_1 accounts_sender_keys_1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.accounts_sender_keys_1
    ADD CONSTRAINT accounts_sender_keys_1_pkey PRIMARY KEY (id);


--
-- Name: accounts_sender_keys_1 accounts_sender_keys_1_private_key_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.accounts_sender_keys_1
    ADD CONSTRAINT accounts_sender_keys_1_private_key_key UNIQUE (private_key);


--
-- Name: florin_apr_recorded_1 florin_apr_recorded_1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.florin_apr_recorded_1
    ADD CONSTRAINT florin_apr_recorded_1_pkey PRIMARY KEY (id);


--
-- Name: florin_faucet_amounts_sent_1 florin_faucet_amounts_sent_1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.florin_faucet_amounts_sent_1
    ADD CONSTRAINT florin_faucet_amounts_sent_1_pkey PRIMARY KEY (id);


--
-- Name: florin_faucet_migrationst florin_faucet_migrationst_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.florin_faucet_migrationst
    ADD CONSTRAINT florin_faucet_migrationst_pkey PRIMARY KEY (version);


--
-- Name: florin_ingestor_checkpointing_1 florin_ingestor_checkpointing_1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.florin_ingestor_checkpointing_1
    ADD CONSTRAINT florin_ingestor_checkpointing_1_pkey PRIMARY KEY (id);


--
-- Name: florin_ingestor_checkpointing_1_testnet_v1 florin_ingestor_checkpointing_1_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.florin_ingestor_checkpointing_1_testnet_v1
    ADD CONSTRAINT florin_ingestor_checkpointing_1_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: florin_migrations florin_migrations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.florin_migrations
    ADD CONSTRAINT florin_migrations_pkey PRIMARY KEY (version);


--
-- Name: florin_questions_and_answers_question_1 florin_questions_and_answers_question_1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.florin_questions_and_answers_question_1
    ADD CONSTRAINT florin_questions_and_answers_question_1_pkey PRIMARY KEY (id);


--
-- Name: florin_questions_and_answers_question_1 florin_questions_and_answers_question_1_question_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.florin_questions_and_answers_question_1
    ADD CONSTRAINT florin_questions_and_answers_question_1_question_key UNIQUE (question);


--
-- Name: liquidations_migrations liquidations_migrations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquidations_migrations
    ADD CONSTRAINT liquidations_migrations_pkey PRIMARY KEY (version);


--
-- Name: liquidator_bot_liquidation_1 liquidator_bot_liquidation_1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquidator_bot_liquidation_1
    ADD CONSTRAINT liquidator_bot_liquidation_1_pkey PRIMARY KEY (id);


--
-- Name: liquidator_position_update_log_1 liquidator_position_update_log_1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquidator_position_update_log_1
    ADD CONSTRAINT liquidator_position_update_log_1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_active_pool_address_added liquity_events_active_pool_address_added_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_active_pool_address_added
    ADD CONSTRAINT liquity_events_active_pool_address_added_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_active_pool_address_added_testnet_v1 liquity_events_active_pool_address_added_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_active_pool_address_added_testnet_v1
    ADD CONSTRAINT liquity_events_active_pool_address_added_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_active_pool_address_changed liquity_events_active_pool_address_changed_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_active_pool_address_changed
    ADD CONSTRAINT liquity_events_active_pool_address_changed_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_active_pool_address_changed_testnet_v1 liquity_events_active_pool_address_changed_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_active_pool_address_changed_testnet_v1
    ADD CONSTRAINT liquity_events_active_pool_address_changed_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_active_pool_bold_debt_updated liquity_events_active_pool_bold_debt_updated_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_active_pool_bold_debt_updated
    ADD CONSTRAINT liquity_events_active_pool_bold_debt_updated_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_active_pool_bold_debt_updated_testnet_v1 liquity_events_active_pool_bold_debt_updated_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_active_pool_bold_debt_updated_testnet_v1
    ADD CONSTRAINT liquity_events_active_pool_bold_debt_updated_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_active_pool_coll_balance_updated liquity_events_active_pool_coll_balance_updated_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_active_pool_coll_balance_updated
    ADD CONSTRAINT liquity_events_active_pool_coll_balance_updated_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_active_pool_coll_balance_updated_testnet_v1 liquity_events_active_pool_coll_balance_updated_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_active_pool_coll_balance_updated_testnet_v1
    ADD CONSTRAINT liquity_events_active_pool_coll_balance_updated_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_add_manager_updated liquity_events_add_manager_updated_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_add_manager_updated
    ADD CONSTRAINT liquity_events_add_manager_updated_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_add_manager_updated_testnet_v1 liquity_events_add_manager_updated_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_add_manager_updated_testnet_v1
    ADD CONSTRAINT liquity_events_add_manager_updated_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_b_updated liquity_events_b_updated_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_b_updated
    ADD CONSTRAINT liquity_events_b_updated_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_b_updated_testnet_v1 liquity_events_b_updated_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_b_updated_testnet_v1
    ADD CONSTRAINT liquity_events_b_updated_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_base_rate_updated liquity_events_base_rate_updated_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_base_rate_updated
    ADD CONSTRAINT liquity_events_base_rate_updated_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_base_rate_updated_testnet_v1 liquity_events_base_rate_updated_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_base_rate_updated_testnet_v1
    ADD CONSTRAINT liquity_events_base_rate_updated_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_batch_updated liquity_events_batch_updated_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_batch_updated
    ADD CONSTRAINT liquity_events_batch_updated_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_batch_updated_testnet_v1 liquity_events_batch_updated_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_batch_updated_testnet_v1
    ADD CONSTRAINT liquity_events_batch_updated_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_batched_trove_updated liquity_events_batched_trove_updated_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_batched_trove_updated
    ADD CONSTRAINT liquity_events_batched_trove_updated_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_batched_trove_updated_testnet_v1 liquity_events_batched_trove_updated_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_batched_trove_updated_testnet_v1
    ADD CONSTRAINT liquity_events_batched_trove_updated_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_bold_token_address_changed liquity_events_bold_token_address_changed_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_bold_token_address_changed
    ADD CONSTRAINT liquity_events_bold_token_address_changed_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_bold_token_address_changed_testnet_v1 liquity_events_bold_token_address_changed_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_bold_token_address_changed_testnet_v1
    ADD CONSTRAINT liquity_events_bold_token_address_changed_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_bold_token_approval liquity_events_bold_token_approval_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_bold_token_approval
    ADD CONSTRAINT liquity_events_bold_token_approval_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_bold_token_approval_testnet_v1 liquity_events_bold_token_approval_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_bold_token_approval_testnet_v1
    ADD CONSTRAINT liquity_events_bold_token_approval_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_bold_token_transfer liquity_events_bold_token_transfer_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_bold_token_transfer
    ADD CONSTRAINT liquity_events_bold_token_transfer_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_bold_token_transfer_testnet_v1 liquity_events_bold_token_transfer_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_bold_token_transfer_testnet_v1
    ADD CONSTRAINT liquity_events_bold_token_transfer_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_borrower_operations_address_added liquity_events_borrower_operations_address_added_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_borrower_operations_address_added
    ADD CONSTRAINT liquity_events_borrower_operations_address_added_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_borrower_operations_address_added_testnet_v1 liquity_events_borrower_operations_address_added_testnet_v_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_borrower_operations_address_added_testnet_v1
    ADD CONSTRAINT liquity_events_borrower_operations_address_added_testnet_v_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_borrower_operations_address_changed liquity_events_borrower_operations_address_changed_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_borrower_operations_address_changed
    ADD CONSTRAINT liquity_events_borrower_operations_address_changed_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_borrower_operations_address_changed_testnet_v1 liquity_events_borrower_operations_address_changed_testnet_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_borrower_operations_address_changed_testnet_v1
    ADD CONSTRAINT liquity_events_borrower_operations_address_changed_testnet_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_coll_balance_updated liquity_events_coll_balance_updated_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_coll_balance_updated
    ADD CONSTRAINT liquity_events_coll_balance_updated_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_coll_balance_updated_testnet_v1 liquity_events_coll_balance_updated_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_coll_balance_updated_testnet_v1
    ADD CONSTRAINT liquity_events_coll_balance_updated_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_coll_sent liquity_events_coll_sent_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_coll_sent
    ADD CONSTRAINT liquity_events_coll_sent_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_coll_sent_testnet_v1 liquity_events_coll_sent_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_coll_sent_testnet_v1
    ADD CONSTRAINT liquity_events_coll_sent_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_coll_surplus_pool_address_changed liquity_events_coll_surplus_pool_address_changed_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_coll_surplus_pool_address_changed
    ADD CONSTRAINT liquity_events_coll_surplus_pool_address_changed_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_coll_surplus_pool_address_changed_testnet_v1 liquity_events_coll_surplus_pool_address_changed_testnet_v_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_coll_surplus_pool_address_changed_testnet_v1
    ADD CONSTRAINT liquity_events_coll_surplus_pool_address_changed_testnet_v_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_coll_token_address_changed liquity_events_coll_token_address_changed_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_coll_token_address_changed
    ADD CONSTRAINT liquity_events_coll_token_address_changed_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_coll_token_address_changed_testnet_v1 liquity_events_coll_token_address_changed_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_coll_token_address_changed_testnet_v1
    ADD CONSTRAINT liquity_events_coll_token_address_changed_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_collateral_registry_address_changed liquity_events_collateral_registry_address_changed_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_collateral_registry_address_changed
    ADD CONSTRAINT liquity_events_collateral_registry_address_changed_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_collateral_registry_address_changed_testnet_v1 liquity_events_collateral_registry_address_changed_testnet_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_collateral_registry_address_changed_testnet_v1
    ADD CONSTRAINT liquity_events_collateral_registry_address_changed_testnet_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_default_pool_address_changed liquity_events_default_pool_address_changed_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_default_pool_address_changed
    ADD CONSTRAINT liquity_events_default_pool_address_changed_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_default_pool_address_changed_testnet_v1 liquity_events_default_pool_address_changed_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_default_pool_address_changed_testnet_v1
    ADD CONSTRAINT liquity_events_default_pool_address_changed_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_default_pool_bold_debt_updated liquity_events_default_pool_bold_debt_updated_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_default_pool_bold_debt_updated
    ADD CONSTRAINT liquity_events_default_pool_bold_debt_updated_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_default_pool_bold_debt_updated_testnet_v1 liquity_events_default_pool_bold_debt_updated_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_default_pool_bold_debt_updated_testnet_v1
    ADD CONSTRAINT liquity_events_default_pool_bold_debt_updated_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_default_pool_coll_balance_updated liquity_events_default_pool_coll_balance_updated_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_default_pool_coll_balance_updated
    ADD CONSTRAINT liquity_events_default_pool_coll_balance_updated_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_default_pool_coll_balance_updated_testnet_v1 liquity_events_default_pool_coll_balance_updated_testnet_v_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_default_pool_coll_balance_updated_testnet_v1
    ADD CONSTRAINT liquity_events_default_pool_coll_balance_updated_testnet_v_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_deposit_operation liquity_events_deposit_operation_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_deposit_operation
    ADD CONSTRAINT liquity_events_deposit_operation_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_deposit_operation_testnet_v1 liquity_events_deposit_operation_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_deposit_operation_testnet_v1
    ADD CONSTRAINT liquity_events_deposit_operation_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_deposit_updated liquity_events_deposit_updated_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_deposit_updated
    ADD CONSTRAINT liquity_events_deposit_updated_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_deposit_updated_testnet_v1 liquity_events_deposit_updated_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_deposit_updated_testnet_v1
    ADD CONSTRAINT liquity_events_deposit_updated_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_gas_pool_address_changed liquity_events_gas_pool_address_changed_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_gas_pool_address_changed
    ADD CONSTRAINT liquity_events_gas_pool_address_changed_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_gas_pool_address_changed_testnet_v1 liquity_events_gas_pool_address_changed_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_gas_pool_address_changed_testnet_v1
    ADD CONSTRAINT liquity_events_gas_pool_address_changed_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_hint_helpers_address_changed liquity_events_hint_helpers_address_changed_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_hint_helpers_address_changed
    ADD CONSTRAINT liquity_events_hint_helpers_address_changed_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_hint_helpers_address_changed_testnet_v1 liquity_events_hint_helpers_address_changed_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_hint_helpers_address_changed_testnet_v1
    ADD CONSTRAINT liquity_events_hint_helpers_address_changed_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_holiday_word_updated liquity_events_holiday_word_updated_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_holiday_word_updated
    ADD CONSTRAINT liquity_events_holiday_word_updated_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_interest_router_address_changed liquity_events_interest_router_address_changed_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_interest_router_address_changed
    ADD CONSTRAINT liquity_events_interest_router_address_changed_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_interest_router_address_changed_testnet_v1 liquity_events_interest_router_address_changed_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_interest_router_address_changed_testnet_v1
    ADD CONSTRAINT liquity_events_interest_router_address_changed_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_last_fee_op_time_updated liquity_events_last_fee_op_time_updated_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_last_fee_op_time_updated
    ADD CONSTRAINT liquity_events_last_fee_op_time_updated_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_last_fee_op_time_updated_testnet_v1 liquity_events_last_fee_op_time_updated_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_last_fee_op_time_updated_testnet_v1
    ADD CONSTRAINT liquity_events_last_fee_op_time_updated_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_last_good_price_updated liquity_events_last_good_price_updated_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_last_good_price_updated
    ADD CONSTRAINT liquity_events_last_good_price_updated_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_last_good_price_updated_testnet_v1 liquity_events_last_good_price_updated_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_last_good_price_updated_testnet_v1
    ADD CONSTRAINT liquity_events_last_good_price_updated_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_liquidation liquity_events_liquidation_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_liquidation
    ADD CONSTRAINT liquity_events_liquidation_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_liquidation_testnet_v1 liquity_events_liquidation_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_liquidation_testnet_v1
    ADD CONSTRAINT liquity_events_liquidation_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_metadata_nft_address_changed liquity_events_metadata_nft_address_changed_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_metadata_nft_address_changed
    ADD CONSTRAINT liquity_events_metadata_nft_address_changed_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_metadata_nft_address_changed_testnet_v1 liquity_events_metadata_nft_address_changed_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_metadata_nft_address_changed_testnet_v1
    ADD CONSTRAINT liquity_events_metadata_nft_address_changed_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_multi_trove_getter_address_changed liquity_events_multi_trove_getter_address_changed_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_multi_trove_getter_address_changed
    ADD CONSTRAINT liquity_events_multi_trove_getter_address_changed_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_multi_trove_getter_address_changed_testnet_v1 liquity_events_multi_trove_getter_address_changed_testnet__pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_multi_trove_getter_address_changed_testnet_v1
    ADD CONSTRAINT liquity_events_multi_trove_getter_address_changed_testnet__pkey PRIMARY KEY (id);


--
-- Name: liquity_events_operation_cancelled liquity_events_operation_cancelled_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_operation_cancelled
    ADD CONSTRAINT liquity_events_operation_cancelled_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_operation_executed liquity_events_operation_executed_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_operation_executed
    ADD CONSTRAINT liquity_events_operation_executed_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_operation_queued liquity_events_operation_queued_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_operation_queued
    ADD CONSTRAINT liquity_events_operation_queued_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_ownership_transferred liquity_events_ownership_transferred_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_ownership_transferred
    ADD CONSTRAINT liquity_events_ownership_transferred_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_ownership_transferred_testnet_v1 liquity_events_ownership_transferred_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_ownership_transferred_testnet_v1
    ADD CONSTRAINT liquity_events_ownership_transferred_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_p_updated liquity_events_p_updated_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_p_updated
    ADD CONSTRAINT liquity_events_p_updated_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_p_updated_testnet_v1 liquity_events_p_updated_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_p_updated_testnet_v1
    ADD CONSTRAINT liquity_events_p_updated_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_price_feed_address_changed liquity_events_price_feed_address_changed_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_price_feed_address_changed
    ADD CONSTRAINT liquity_events_price_feed_address_changed_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_price_feed_address_changed_testnet_v1 liquity_events_price_feed_address_changed_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_price_feed_address_changed_testnet_v1
    ADD CONSTRAINT liquity_events_price_feed_address_changed_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_redemption_fee_paid_to_trove liquity_events_redemption_fee_paid_to_trove_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_redemption_fee_paid_to_trove
    ADD CONSTRAINT liquity_events_redemption_fee_paid_to_trove_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_redemption_fee_paid_to_trove_testnet_v1 liquity_events_redemption_fee_paid_to_trove_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_redemption_fee_paid_to_trove_testnet_v1
    ADD CONSTRAINT liquity_events_redemption_fee_paid_to_trove_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_redemption liquity_events_redemption_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_redemption
    ADD CONSTRAINT liquity_events_redemption_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_redemption_testnet_v1 liquity_events_redemption_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_redemption_testnet_v1
    ADD CONSTRAINT liquity_events_redemption_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_remove_manager_and_receiver_updated liquity_events_remove_manager_and_receiver_updated_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_remove_manager_and_receiver_updated
    ADD CONSTRAINT liquity_events_remove_manager_and_receiver_updated_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_remove_manager_and_receiver_updated_testnet_v1 liquity_events_remove_manager_and_receiver_updated_testnet_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_remove_manager_and_receiver_updated_testnet_v1
    ADD CONSTRAINT liquity_events_remove_manager_and_receiver_updated_testnet_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_s_updated liquity_events_s_updated_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_s_updated
    ADD CONSTRAINT liquity_events_s_updated_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_s_updated_testnet_v1 liquity_events_s_updated_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_s_updated_testnet_v1
    ADD CONSTRAINT liquity_events_s_updated_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_scale_updated liquity_events_scale_updated_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_scale_updated
    ADD CONSTRAINT liquity_events_scale_updated_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_scale_updated_testnet_v1 liquity_events_scale_updated_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_scale_updated_testnet_v1
    ADD CONSTRAINT liquity_events_scale_updated_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_shut_down_from_oracle_failure liquity_events_shut_down_from_oracle_failure_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_shut_down_from_oracle_failure
    ADD CONSTRAINT liquity_events_shut_down_from_oracle_failure_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_shut_down_from_oracle_failure_testnet_v1 liquity_events_shut_down_from_oracle_failure_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_shut_down_from_oracle_failure_testnet_v1
    ADD CONSTRAINT liquity_events_shut_down_from_oracle_failure_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_sorted_troves_address_changed liquity_events_sorted_troves_address_changed_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_sorted_troves_address_changed
    ADD CONSTRAINT liquity_events_sorted_troves_address_changed_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_sorted_troves_address_changed_testnet_v1 liquity_events_sorted_troves_address_changed_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_sorted_troves_address_changed_testnet_v1
    ADD CONSTRAINT liquity_events_sorted_troves_address_changed_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_stability_pool_address_added liquity_events_stability_pool_address_added_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_stability_pool_address_added
    ADD CONSTRAINT liquity_events_stability_pool_address_added_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_stability_pool_address_added_testnet_v1 liquity_events_stability_pool_address_added_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_stability_pool_address_added_testnet_v1
    ADD CONSTRAINT liquity_events_stability_pool_address_added_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_stability_pool_address_changed liquity_events_stability_pool_address_changed_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_stability_pool_address_changed
    ADD CONSTRAINT liquity_events_stability_pool_address_changed_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_stability_pool_address_changed_testnet_v1 liquity_events_stability_pool_address_changed_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_stability_pool_address_changed_testnet_v1
    ADD CONSTRAINT liquity_events_stability_pool_address_changed_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_stability_pool_bold_balance_updated liquity_events_stability_pool_bold_balance_updated_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_stability_pool_bold_balance_updated
    ADD CONSTRAINT liquity_events_stability_pool_bold_balance_updated_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_stability_pool_bold_balance_updated_testnet_v1 liquity_events_stability_pool_bold_balance_updated_testnet_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_stability_pool_bold_balance_updated_testnet_v1
    ADD CONSTRAINT liquity_events_stability_pool_bold_balance_updated_testnet_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_stability_pool_coll_balance_updated liquity_events_stability_pool_coll_balance_updated_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_stability_pool_coll_balance_updated
    ADD CONSTRAINT liquity_events_stability_pool_coll_balance_updated_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_stability_pool_coll_balance_updated_testnet_v1 liquity_events_stability_pool_coll_balance_updated_testnet_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_stability_pool_coll_balance_updated_testnet_v1
    ADD CONSTRAINT liquity_events_stability_pool_coll_balance_updated_testnet_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_stock_market_word_updated liquity_events_stock_market_word_updated_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_stock_market_word_updated
    ADD CONSTRAINT liquity_events_stock_market_word_updated_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_storage_wiped liquity_events_storage_wiped_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_storage_wiped
    ADD CONSTRAINT liquity_events_storage_wiped_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_trove_manager_address_added liquity_events_trove_manager_address_added_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_trove_manager_address_added
    ADD CONSTRAINT liquity_events_trove_manager_address_added_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_trove_manager_address_added_testnet_v1 liquity_events_trove_manager_address_added_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_trove_manager_address_added_testnet_v1
    ADD CONSTRAINT liquity_events_trove_manager_address_added_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_trove_manager_address_changed liquity_events_trove_manager_address_changed_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_trove_manager_address_changed
    ADD CONSTRAINT liquity_events_trove_manager_address_changed_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_trove_manager_address_changed_testnet_v1 liquity_events_trove_manager_address_changed_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_trove_manager_address_changed_testnet_v1
    ADD CONSTRAINT liquity_events_trove_manager_address_changed_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_trove_nft_address_changed liquity_events_trove_nft_address_changed_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_trove_nft_address_changed
    ADD CONSTRAINT liquity_events_trove_nft_address_changed_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_trove_nft_address_changed_testnet_v1 liquity_events_trove_nft_address_changed_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_trove_nft_address_changed_testnet_v1
    ADD CONSTRAINT liquity_events_trove_nft_address_changed_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_trove_nft_approval_for_all liquity_events_trove_nft_approval_for_all_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_trove_nft_approval_for_all
    ADD CONSTRAINT liquity_events_trove_nft_approval_for_all_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_trove_nft_approval_for_all_testnet_v1 liquity_events_trove_nft_approval_for_all_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_trove_nft_approval_for_all_testnet_v1
    ADD CONSTRAINT liquity_events_trove_nft_approval_for_all_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_trove_nft_approval liquity_events_trove_nft_approval_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_trove_nft_approval
    ADD CONSTRAINT liquity_events_trove_nft_approval_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_trove_nft_approval_testnet_v1 liquity_events_trove_nft_approval_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_trove_nft_approval_testnet_v1
    ADD CONSTRAINT liquity_events_trove_nft_approval_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_trove_nft_transfer liquity_events_trove_nft_transfer_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_trove_nft_transfer
    ADD CONSTRAINT liquity_events_trove_nft_transfer_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_trove_nft_transfer_testnet_v1 liquity_events_trove_nft_transfer_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_trove_nft_transfer_testnet_v1
    ADD CONSTRAINT liquity_events_trove_nft_transfer_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_trove_operation liquity_events_trove_operation_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_trove_operation
    ADD CONSTRAINT liquity_events_trove_operation_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_trove_operation_testnet_v1 liquity_events_trove_operation_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_trove_operation_testnet_v1
    ADD CONSTRAINT liquity_events_trove_operation_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_trove_updated liquity_events_trove_updated_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_trove_updated
    ADD CONSTRAINT liquity_events_trove_updated_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_trove_updated_testnet_v1 liquity_events_trove_updated_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_trove_updated_testnet_v1
    ADD CONSTRAINT liquity_events_trove_updated_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_upgraded liquity_events_upgraded_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_upgraded
    ADD CONSTRAINT liquity_events_upgraded_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_weth_address_changed liquity_events_weth_address_changed_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_weth_address_changed
    ADD CONSTRAINT liquity_events_weth_address_changed_pkey PRIMARY KEY (id);


--
-- Name: liquity_events_weth_address_changed_testnet_v1 liquity_events_weth_address_changed_testnet_v1_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.liquity_events_weth_address_changed_testnet_v1
    ADD CONSTRAINT liquity_events_weth_address_changed_testnet_v1_pkey PRIMARY KEY (id);


--
-- Name: yearn_events_approval yearn_events_approval_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_approval
    ADD CONSTRAINT yearn_events_approval_pkey PRIMARY KEY (id);


--
-- Name: yearn_events_debt_purchased yearn_events_debt_purchased_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_debt_purchased
    ADD CONSTRAINT yearn_events_debt_purchased_pkey PRIMARY KEY (id);


--
-- Name: yearn_events_debt_updated yearn_events_debt_updated_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_debt_updated
    ADD CONSTRAINT yearn_events_debt_updated_pkey PRIMARY KEY (id);


--
-- Name: yearn_events_deposit yearn_events_deposit_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_deposit
    ADD CONSTRAINT yearn_events_deposit_pkey PRIMARY KEY (id);


--
-- Name: yearn_events_factory_shutdown yearn_events_factory_shutdown_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_factory_shutdown
    ADD CONSTRAINT yearn_events_factory_shutdown_pkey PRIMARY KEY (id);


--
-- Name: yearn_events_governance_transferred yearn_events_governance_transferred_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_governance_transferred
    ADD CONSTRAINT yearn_events_governance_transferred_pkey PRIMARY KEY (id);


--
-- Name: yearn_events_new_vault yearn_events_new_vault_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_new_vault
    ADD CONSTRAINT yearn_events_new_vault_pkey PRIMARY KEY (id);


--
-- Name: yearn_events_removed_custom_protocol_fee yearn_events_removed_custom_protocol_fee_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_removed_custom_protocol_fee
    ADD CONSTRAINT yearn_events_removed_custom_protocol_fee_pkey PRIMARY KEY (id);


--
-- Name: yearn_events_role_set yearn_events_role_set_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_role_set
    ADD CONSTRAINT yearn_events_role_set_pkey PRIMARY KEY (id);


--
-- Name: yearn_events_shutdown yearn_events_shutdown_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_shutdown
    ADD CONSTRAINT yearn_events_shutdown_pkey PRIMARY KEY (id);


--
-- Name: yearn_events_strategy_changed yearn_events_strategy_changed_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_strategy_changed
    ADD CONSTRAINT yearn_events_strategy_changed_pkey PRIMARY KEY (id);


--
-- Name: yearn_events_strategy_reported yearn_events_strategy_reported_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_strategy_reported
    ADD CONSTRAINT yearn_events_strategy_reported_pkey PRIMARY KEY (id);


--
-- Name: yearn_events_transfer yearn_events_transfer_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_transfer
    ADD CONSTRAINT yearn_events_transfer_pkey PRIMARY KEY (id);


--
-- Name: yearn_events_update_accountant yearn_events_update_accountant_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_update_accountant
    ADD CONSTRAINT yearn_events_update_accountant_pkey PRIMARY KEY (id);


--
-- Name: yearn_events_update_auto_allocate yearn_events_update_auto_allocate_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_update_auto_allocate
    ADD CONSTRAINT yearn_events_update_auto_allocate_pkey PRIMARY KEY (id);


--
-- Name: yearn_events_update_custom_protocol_fee yearn_events_update_custom_protocol_fee_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_update_custom_protocol_fee
    ADD CONSTRAINT yearn_events_update_custom_protocol_fee_pkey PRIMARY KEY (id);


--
-- Name: yearn_events_update_default_queue yearn_events_update_default_queue_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_update_default_queue
    ADD CONSTRAINT yearn_events_update_default_queue_pkey PRIMARY KEY (id);


--
-- Name: yearn_events_update_deposit_hook yearn_events_update_deposit_hook_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_update_deposit_hook
    ADD CONSTRAINT yearn_events_update_deposit_hook_pkey PRIMARY KEY (id);


--
-- Name: yearn_events_update_deposit_limit yearn_events_update_deposit_limit_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_update_deposit_limit
    ADD CONSTRAINT yearn_events_update_deposit_limit_pkey PRIMARY KEY (id);


--
-- Name: yearn_events_update_future_role_manager yearn_events_update_future_role_manager_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_update_future_role_manager
    ADD CONSTRAINT yearn_events_update_future_role_manager_pkey PRIMARY KEY (id);


--
-- Name: yearn_events_update_minimum_total_idle yearn_events_update_minimum_total_idle_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_update_minimum_total_idle
    ADD CONSTRAINT yearn_events_update_minimum_total_idle_pkey PRIMARY KEY (id);


--
-- Name: yearn_events_update_paused yearn_events_update_paused_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_update_paused
    ADD CONSTRAINT yearn_events_update_paused_pkey PRIMARY KEY (id);


--
-- Name: yearn_events_update_pending_governance yearn_events_update_pending_governance_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_update_pending_governance
    ADD CONSTRAINT yearn_events_update_pending_governance_pkey PRIMARY KEY (id);


--
-- Name: yearn_events_update_profit_max_unlock_time yearn_events_update_profit_max_unlock_time_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_update_profit_max_unlock_time
    ADD CONSTRAINT yearn_events_update_profit_max_unlock_time_pkey PRIMARY KEY (id);


--
-- Name: yearn_events_update_protocol_fee_bps yearn_events_update_protocol_fee_bps_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_update_protocol_fee_bps
    ADD CONSTRAINT yearn_events_update_protocol_fee_bps_pkey PRIMARY KEY (id);


--
-- Name: yearn_events_update_protocol_fee_recipient yearn_events_update_protocol_fee_recipient_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_update_protocol_fee_recipient
    ADD CONSTRAINT yearn_events_update_protocol_fee_recipient_pkey PRIMARY KEY (id);


--
-- Name: yearn_events_update_role_manager yearn_events_update_role_manager_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_update_role_manager
    ADD CONSTRAINT yearn_events_update_role_manager_pkey PRIMARY KEY (id);


--
-- Name: yearn_events_update_transfer_hook yearn_events_update_transfer_hook_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_update_transfer_hook
    ADD CONSTRAINT yearn_events_update_transfer_hook_pkey PRIMARY KEY (id);


--
-- Name: yearn_events_update_use_default_queue yearn_events_update_use_default_queue_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_update_use_default_queue
    ADD CONSTRAINT yearn_events_update_use_default_queue_pkey PRIMARY KEY (id);


--
-- Name: yearn_events_update_withdraw_hook yearn_events_update_withdraw_hook_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_update_withdraw_hook
    ADD CONSTRAINT yearn_events_update_withdraw_hook_pkey PRIMARY KEY (id);


--
-- Name: yearn_events_updated_max_debt_for_strategy yearn_events_updated_max_debt_for_strategy_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_updated_max_debt_for_strategy
    ADD CONSTRAINT yearn_events_updated_max_debt_for_strategy_pkey PRIMARY KEY (id);


--
-- Name: yearn_events_withdraw yearn_events_withdraw_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.yearn_events_withdraw
    ADD CONSTRAINT yearn_events_withdraw_pkey PRIMARY KEY (id);


--
-- Name: accounts_executed_transactions_2_desc__idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX accounts_executed_transactions_2_desc__idx ON public.accounts_executed_transactions_2 USING btree (desc_);


--
-- Name: accounts_executed_transactions_2_eoa_addr_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX accounts_executed_transactions_2_eoa_addr_idx ON public.accounts_executed_transactions_2 USING btree (eoa_addr);


--
-- Name: accounts_executed_transactions_2_transaction_hash_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX accounts_executed_transactions_2_transaction_hash_idx ON public.accounts_executed_transactions_2 USING btree (transaction_hash);


--
-- Name: accounts_secrets_nonces_1_secret_id_consumed_nonce_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX accounts_secrets_nonces_1_secret_id_consumed_nonce_idx ON public.accounts_secrets_nonces_1 USING btree (secret_id, consumed_nonce);


--
-- Name: accounts_secrets_nonces_2_eoa_addr_nonce_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX accounts_secrets_nonces_2_eoa_addr_nonce_idx ON public.accounts_secrets_nonces_2 USING btree (eoa_addr, nonce);


--
-- Name: florin_apr_recorded_1_stability_pool_active_pool_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX florin_apr_recorded_1_stability_pool_active_pool_idx ON public.florin_apr_recorded_1 USING btree (stability_pool, active_pool);


--
-- Name: florin_faucet_amounts_sent_1_recipient_2hour; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX florin_faucet_amounts_sent_1_recipient_2hour ON public.florin_faucet_amounts_sent_1 USING btree (recipient, ((date_trunc('day'::text, created_by) + ('02:00:00'::interval * (floor((EXTRACT(hour FROM created_by) / (2)::numeric)))::double precision))));


--
-- Name: liquidator_position_update_log_1_batch_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX liquidator_position_update_log_1_batch_id_idx ON public.liquidator_position_update_log_1 USING btree (batch_id);


--
-- Name: liquidator_position_update_log_1_trove_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX liquidator_position_update_log_1_trove_id_idx ON public.liquidator_position_update_log_1 USING btree (trove_id);


--
-- Name: liquity_events_b_updated_pool_block_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX liquity_events_b_updated_pool_block_id_idx ON public.liquity_events_b_updated USING btree (emitter_addr, block_number, id);


--
-- Name: liquity_events_holiday_word_u_emitter_addr_key_block_number_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX liquity_events_holiday_word_u_emitter_addr_key_block_number_idx ON public.liquity_events_holiday_word_updated USING btree (emitter_addr, key, block_number DESC, id DESC);


--
-- Name: liquity_events_p_updated_pool_block_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX liquity_events_p_updated_pool_block_id_idx ON public.liquity_events_p_updated USING btree (emitter_addr, block_number, id);


--
-- Name: liquity_events_stock_market_wo_emitter_addr_block_number_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX liquity_events_stock_market_wo_emitter_addr_block_number_id_idx ON public.liquity_events_stock_market_word_updated USING btree (emitter_addr, block_number DESC, id DESC);


--
-- PostgreSQL database dump complete
--

\unrestrict pQZoXZ1t5gafhiSpciYCJh8oYOyVYJQ5Iogr0BsaA31FROdNu2X34saVp5bJ3kG


--
-- Dbmate schema migrations
--

INSERT INTO public.florin_migrations (version) VALUES
    ('1789985083'),
    ('1789985084'),
    ('1790683508'),
    ('1794481872'),
    ('1794483397'),
    ('1794496177'),
    ('1794918000'),
    ('1795005000'),
    ('1796716961'),
    ('1796722361'),
    ('1796829142'),
    ('1797609600');
