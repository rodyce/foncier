-- Runs every business rule (system.br_definition) once and reports the ones
-- that raise an error. Nothing is changed: it all runs in one transaction that
-- is rolled back. Works on any server, including managed cloud databases:
--
--   psql "host=... dbname=sola user=sola" -f database/tests/check_business_rules.sql
--
-- Each #{parameter} is replaced by '0', so this finds rules that cannot run
-- (missing columns, functions or sequences), not wrong results.
\set QUIET on
\pset footer off
BEGIN;
SET LOCAL search_path = public, system, application, cadastre, administrative,
    party, source, transaction, document, address, bulk_operation, opentenure;

CREATE TEMP TABLE rule_errors (br_id text, state text, message text) ON COMMIT DROP;
CREATE TEMP TABLE rule_total (checked int) ON COMMIT DROP;

DO $$
DECLARE
    rule record;
    statement text;
    checked int := 0;
BEGIN
    FOR rule IN SELECT br_id, body FROM system.br_definition
                WHERE current_date BETWEEN active_from AND active_until
                ORDER BY br_id
    LOOP
        statement := regexp_replace(rule.body, '''#\{[^}]*\}''', '''0''', 'g');
        statement := regexp_replace(statement, '#\{[^}]*\}', '''0''', 'g');
        checked := checked + 1;
        BEGIN
            EXECUTE statement;
        EXCEPTION WHEN OTHERS THEN
            INSERT INTO rule_errors VALUES (rule.br_id, SQLSTATE, SQLERRM);
        END;
    END LOOP;
    INSERT INTO rule_total VALUES (checked);
END $$;

SELECT checked AS rules_checked, (SELECT count(*) FROM rule_errors) AS rules_failing
FROM rule_total;
SELECT br_id, state, left(message, 100) AS error FROM rule_errors ORDER BY br_id;
ROLLBACK;
