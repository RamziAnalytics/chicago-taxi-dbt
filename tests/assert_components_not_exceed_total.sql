{{ config(severity = 'warn') }}
-- Asserts that the broken-out charge components never EXCEED the trip total.
-- A positive gap (components < total) is expected: Chicago taxi totals include
-- an additional surcharge/fee not decomposed into fare/tips/tolls/extras.
-- This test fails only on the impossible case (components > total), which would
-- indicate genuine data corruption.
-- the one-cent epsilon handles float precision(0.01)

select
    trip_id,
    trip_total,
    (coalesce(fare, 0)
     + coalesce(tips, 0)
     + coalesce(tolls, 0)
     + coalesce(extras, 0)) as component_sum
from {{ ref('fct_trips') }}
where (coalesce(fare, 0)
       + coalesce(tips, 0)
       + coalesce(tolls, 0)
       + coalesce(extras, 0)) - trip_total > 0.01
