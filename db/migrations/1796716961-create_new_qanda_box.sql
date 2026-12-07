-- migrate:up

CREATE TABLE florin_questions_and_answers_question_1 (
	id SERIAL PRIMARY KEY,
	created_by TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
	ip VARCHAR NOT NULL,
	question VARCHAR NOT NULL UNIQUE
);

CREATE FUNCTION florin_insert_question_1(p_ip VARCHAR, p_question VARCHAR)
RETURNS INTEGER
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

-- migrate:down
