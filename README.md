# dbt + Snowflake Case Studies

A beginner-friendly dbt project on Snowflake, built as three case studies. It covers the core dbt workflow (sources, staging, snapshots, incremental models, macros, tests, docs) and near-real-time pipelines that use Snowflake **Streams** and **Tasks**.

## Tech stack

- **Snowflake** (trial account, Standard edition)
- **dbt Core** 1.12 with the **dbt-snowflake** adapter
- **Python** 3.13 (virtual environment)
- **VS Code** with Git Bash on Windows

## The three case studies

### Case Study 1: Beginner mini pipeline

Raw tables: `raw_customers`, `raw_orders_header`

| Task | What was built |
|---|---|
| Sources | `models/staging/sources.yml` |
| Staging models | `stg_customers`, `stg_orders` |
| Snapshot (SCD2, timestamp strategy) | `snapshots/customers_snapshot.sql` |
| Incremental model (merge) | `models/marts/fct_orders.sql` |
| Macro | `macros/format_name.sql` |
| Generic tests | `unique`, `not_null`, `accepted_values`, `relationships` in `models/staging/schema.yml` |
| Singular test | `tests/assert_no_future_orders.sql` |
| Docs | `dbt docs generate` and `dbt docs serve` |

### Case Study 2: Order ingestion with Streams and Tasks

Raw table: `raw_orders_header`

```
raw_orders_header -> stream -> task (every 30 min) -> orders_staging
                                                          |
                                      stg_orders_incremental -> fct_orders_streamed (merge)
```

- Snowflake objects: `snowflake_setup/case_study_2_stream_and_task.sql`
- dbt models: `stg_orders_incremental`, `fct_orders_streamed`
- SLA freshness tests on the `streaming` source (warn after 1 hour, error after 2 hours)
- Tests on the fact table: `unique` and `not_null` on `order_id`, and a `relationships` test on `customer_id` (`models/marts/schema.yml`)

### Case Study 3: Marketing events pipeline

Raw table: `raw_marketing_events`

```
raw_marketing_events -> stream -> task (every 15 min) -> marketing_events_curated
                                                              |
                                          stg_marketing_events -> int_event_timeline
```

- Snowflake objects: `snowflake_setup/case_study_3_stream_and_task.sql`
- dbt models: `stg_marketing_events`, `int_event_timeline` (event order, previous event and minutes between events per customer, using window functions)
- Macro: `macros/standardize_channel.sql` (lowercase, underscores, no stray spaces)
- Tests: `accepted_values` for `event_type` (including `form_submit`) and `tests/assert_event_timestamps_not_null.sql`

## Project structure

```
.
├── macros/
│   ├── format_name.sql
│   └── standardize_channel.sql
├── models/
│   ├── staging/        sources, staging models, schema.yml
│   ├── intermediate/   int_event_timeline
│   └── marts/          fct_orders, fct_orders_streamed, schema.yml
├── seeds/              raw CSV files
├── snapshots/          customers_snapshot
├── snowflake_setup/    SQL for streams, tables and tasks
├── tests/              singular tests
└── dbt_project.yml
```

## How to run it

### 1. Create the Snowflake workspace

Run once in Snowsight as `ACCOUNTADMIN` (replace `YOUR_USERNAME`):

```sql
USE ROLE ACCOUNTADMIN;

CREATE WAREHOUSE IF NOT EXISTS DBT_WH
  WAREHOUSE_SIZE = 'XSMALL' AUTO_SUSPEND = 60 AUTO_RESUME = TRUE INITIALLY_SUSPENDED = TRUE;
CREATE DATABASE IF NOT EXISTS DBT_DB;
CREATE SCHEMA IF NOT EXISTS DBT_DB.DEV;
CREATE ROLE IF NOT EXISTS DBT_ROLE;

GRANT USAGE, OPERATE ON WAREHOUSE DBT_WH TO ROLE DBT_ROLE;
GRANT ALL PRIVILEGES ON DATABASE DBT_DB TO ROLE DBT_ROLE;
GRANT ALL PRIVILEGES ON SCHEMA DBT_DB.DEV TO ROLE DBT_ROLE;
GRANT EXECUTE TASK ON ACCOUNT TO ROLE DBT_ROLE;
GRANT ROLE DBT_ROLE TO USER YOUR_USERNAME;
```

### 2. Set up Python and dbt

```bash
python -m venv dbt-core
source dbt-core/Scripts/activate     # Git Bash on Windows
pip install dbt-core dbt-snowflake
```

### 3. Configure the connection

dbt reads your login from `~/.dbt/profiles.yml`, which lives **outside** this repository so that credentials are never committed.

```yaml
dbt_assignment:
  target: dev
  outputs:
    dev:
      type: snowflake
      account: <your_account_identifier>
      user: <your_username>
      password: <your_password>
      role: DBT_ROLE
      warehouse: DBT_WH
      database: DBT_DB
      schema: DEV
      threads: 4
```

Then check the connection:

```bash
dbt debug
```

### 4. Load the raw data

```bash
dbt seed
```

Run `dbt seed` before creating the streams. A re-seed rewrites the raw tables and upsets any stream attached to them.

### 5. Create the streams, tables and tasks

Run the two files in `snowflake_setup/` in Snowsight (Case Study 2 first, then Case Study 3).

### 6. Build, test and document

```bash
dbt snapshot
dbt run
dbt test
dbt source freshness
dbt docs generate
dbt docs serve
```

## Notes

- Streams only record rows that arrive **after** they are created, so the streamed models start with the new rows you insert, not the historical CSV data.
- The tasks check `SYSTEM$STREAM_HAS_DATA` before running, so the warehouse is not started when there is nothing new to load.
- `loaded_at` is stored in the Snowflake account's time zone, so the freshness check converts it to UTC in `sources.yml`. Adjust the time zone there if your account uses a different one.
- `raw_financial_ledger.csv` and `raw_products.csv` are loaded as seeds but are not used by these three case studies.

## Learning notes

Step-by-step guides with the task statement, code and a line-by-line explanation for each case study are kept separately as PDFs.
