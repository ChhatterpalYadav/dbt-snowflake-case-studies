-- Case Study 3: Snowflake objects that feed the dbt marketing events models.
-- Run once in Snowsight, in this order, before running dbt.
-- Needs the one-time grant from Case Study 2 (GRANT EXECUTE TASK ON ACCOUNT TO ROLE DBT_ROLE).

USE ROLE DBT_ROLE;
USE WAREHOUSE DBT_WH;
USE SCHEMA DBT_DB.DEV;

-- 1. Stream: records new rows added to the raw events table (inserts only)
CREATE STREAM IF NOT EXISTS RAW_MARKETING_EVENTS_STREAM
  ON TABLE RAW_MARKETING_EVENTS
  APPEND_ONLY = TRUE;

-- 2. Curated table: same columns as the raw table, plus the load time
CREATE TABLE IF NOT EXISTS MARKETING_EVENTS_CURATED AS
SELECT
    event_id,
    customer_id,
    channel,
    event_type,
    event_ts,
    campaign_id,
    spend,
    CURRENT_TIMESTAMP()::TIMESTAMP_NTZ AS loaded_at
FROM RAW_MARKETING_EVENTS
WHERE 1 = 0;

-- 3. Task: every 15 minutes, copy new stream rows into the curated table.
--    Skips the run (and the warehouse) when the stream is empty.
CREATE OR REPLACE TASK LOAD_MARKETING_EVENTS_TASK
  WAREHOUSE = DBT_WH
  SCHEDULE = '15 MINUTE'
  WHEN SYSTEM$STREAM_HAS_DATA('RAW_MARKETING_EVENTS_STREAM')
AS
  INSERT INTO MARKETING_EVENTS_CURATED
         (event_id, customer_id, channel, event_type, event_ts, campaign_id, spend, loaded_at)
  SELECT event_id, customer_id, channel, event_type, event_ts, campaign_id, spend, CURRENT_TIMESTAMP()
  FROM RAW_MARKETING_EVENTS_STREAM;

-- 4. Tasks start suspended. Turn the schedule on:
ALTER TASK LOAD_MARKETING_EVENTS_TASK RESUME;