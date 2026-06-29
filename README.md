# Chicago Taxi Trips — dbt + BigQuery Dimensional Model

A small, production-shaped analytics-engineering project: a tested, documented star schema built with dbt Core on BigQuery, using the public bigquery-public-data.chicago_taxi_trips dataset. This is my first dbt/BigQuery project; the modelling experience behind it comes from four years of T-SQL, dimensional modelling, and Power BI semantic models on Microsoft Fabric/Azure.

## Architecture

- Source: bigquery-public-data.chicago_taxi_trips.taxi_trips
- stg_taxi_trips — staging: rename, cast, light cleaning (view)
- dim_payment_type — dimension with surrogate key
- dim_company — dimension with surrogate key
- fct_trips — fact table, incremental, partitioned by day

Staging mirrors the source: renamed columns, no business logic, materialised as a view. One staging model per source table, so a source-side change is isolated to a single file. Marts hold all business logic: one fact and two dimensions forming a star schema, joined on surrogate keys.

## Fact-table grain

One row per valid Chicago taxi trip, identified by trip_id (unique_key in the source). Grain is verified, not assumed: a unique test on trip_id asserts count(*) = count(distinct trip_id) on every build. The test is the grain claim, made executable. "Valid" is a deliberate scoping decision: trips with trip_seconds <= 0 or trip_miles <= 0 are filtered out in the fact (a business rule in the marts layer, not staging). This is intentional, visible row loss — distinct from accidental loss via an inner join, which the model avoids.

## Dimensions

dim_payment_type and dim_company each hold one row per distinct value with a surrogate key. Surrogate keys decouple the fact from the dimension's descriptive text: if "Credit Card" is renamed, only one dimension row changes and no join breaks. Joins use LEFT JOIN, never INNER JOIN — a fact whose grain is one row per trip must never silently drop trips. An unmatched key arrives as NULL rather than dropping the row. dim_company contains hundreds of messy values; these are not cleaned, because cosmetic cleaning doesn't affect grain or joins and a transformation that loses information is a decision requiring evidence.

## Incremental loads — an honest finding

fct_trips is incremental with insert_overwrite and daily partitioning on trip_start_date. The source is ~213M rows; a full rebuild scans ~54 GiB, so daily rebuilds would scan ~1.6 TB/month re-processing trips that never change. A naive incremental filter silently drops late-arriving trips, so a 3-day lookback window plus a unique_key (trip_id) keeps it correct and idempotent.

Measured: a merge run scanned 101 GiB to change 32k rows — more than a full rebuild — because merge scans the target to match keys. insert_overwrite replaces whole partitions instead. Known limitation: even so, incremental runs still scan ~54 GiB, because staging is a view over an unprunable source. The fix is to materialise staging as a table partitioned by date. Daily partitions over 12 years exceed BigQuery's 4000-partition limit, so the fact is scoped to 2020+.

## Testing

dbt test — 8 passing, 1 warning. Generic tests (unique, not_null, relationships) on the fact and dimensions. A singular test (assert_components_not_exceed_total) was developed through investigation: an initial equality check failed on 5.3M rows (an undisclosed city surcharge in the total), a reframed check failed on 87k rows (floating-point noise, fixed with a one-cent epsilon), and the final test flagged 4 rows including a $4,000.45 fare on a $4.50 total — genuine corruption. Set to severity warn: surfaced every run, not blocking.

## How to run

gcloud auth application-default login; pip install dbt-core dbt-bigquery; dbt deps; dbt run; dbt test; dbt docs generate. Requires a BigQuery project with billing enabled (free tier sufficient). OAuth auth deliberately — no service-account key files in a public repo.

## SCD2 (design note)

Taxi dimensions are static reference data, so SCD2 is deliberately not implemented — tracking history on values that never change adds no value. Where it would apply, the approach is a dbt snapshot keyed by surrogate key.

## What I'd add for production

Partition staging as a table so incremental can prune the source; CI running dbt build on each PR; source freshness checks; an evidence-based fare upper bound for outliers; an unknown-member row per dimension; hosted docs.
