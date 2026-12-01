-- Case Study 2: Snowflake objects that feed the dbt streaming models.
-- Run once in Snowsight, in this order, before running dbt.

USE ROLE DBT_ROLE;
USE WAREHOUSE DBT_WH;
USE SCHEMA DBT_DB.DEV;

-- 1. Stream: records new rows added to the raw orders table (inserts only)
CREATE STREAM IF NOT EXISTS RAW_ORDERS_HEADER_STREAM
  ON TABLE RAW_ORDERS_HEADER
  APPEND_ONLY = TRUE;

-- 2. Staging table: same columns as the raw table, plus the load time
CREATE TABLE IF NOT EXISTS ORDERS_STAGING AS
SELECT
    order_id,
    customer_id,
    order_ts,
    order_status,
    CURRENT_TIMESTAMP()::TIMESTAMP_NTZ AS loaded_at
FROM RAW_ORDERS_HEADER
WHERE 1 = 0;

-- 3. Task: every 30 minutes, copy new stream rows into the staging table.
--    Skips the run (and the warehouse) when the stream is empty.
--    One-time, as ACCOUNTADMIN: GRANT EXECUTE TASK ON ACCOUNT TO ROLE DBT_ROLE;
CREATE OR REPLACE TASK LOAD_ORDERS_FROM_STREAM_TASK
  WAREHOUSE = DBT_WH
  SCHEDULE = '30 MINUTE'
  WHEN SYSTEM$STREAM_HAS_DATA('RAW_ORDERS_HEADER_STREAM')
AS
  INSERT INTO ORDERS_STAGING (order_id, customer_id, order_ts, order_status, loaded_at)
  SELECT order_id, customer_id, order_ts, order_status, CURRENT_TIMESTAMP()
  FROM RAW_ORDERS_HEADER_STREAM;

-- 4. Tasks start suspended. Turn the schedule on:
ALTER TASK LOAD_ORDERS_FROM_STREAM_TASK RESUME;