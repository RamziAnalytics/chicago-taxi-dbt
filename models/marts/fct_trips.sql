{{
    config(
        materialized = 'incremental',
        unique_key = 'trip_id',
        incremental_strategy = 'insert_overwrite',
        partition_by = {
            'field': 'trip_start_date',
            'data_type': 'date',
            'granularity': 'day'
        }
    )
}}

with trips as (

    select *
    from {{ ref('stg_taxi_trips') }}
    where trip_start_timestamp >= '2020-01-01'

),

payment_types as (

    select * from {{ ref('dim_payment_type') }}

),

companies as (

    select * from {{ ref('dim_company') }}

),

final as (

    select
        -- grain: one row per trip
        trips.trip_id,

        -- degenerate dimension (identifier kept on the fact)
        trips.taxi_id,

        -- foreign keys to dimensions
        payment_types.payment_type_key,
        companies.company_key,

        -- timestamps
        trips.trip_start_timestamp,
        trips.trip_end_timestamp,
date(trips.trip_start_timestamp) as trip_start_date,

        -- measures
        trips.trip_seconds,
        trips.trip_miles,
        trips.fare,
        trips.tips,
        trips.tolls,
        trips.extras,
        trips.trip_total

    from trips
    left join payment_types
        on trips.payment_type = payment_types.payment_type
    left join companies
        on trips.company = companies.company
    where trips.trip_seconds > 0
      and trips.trip_miles > 0

{% if is_incremental() %}
      and date(trips.trip_start_timestamp) >= (
          select date_sub(max(trip_start_date), interval 3 day)
          from {{ this }}
      )
      {% endif %}
)

select * from final
