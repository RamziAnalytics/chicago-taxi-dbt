with source as (

    select * from {{ source('chicago_taxi', 'taxi_trips') }}

),

renamed as (

    select
        -- identifiers
        unique_key as trip_id,
        taxi_id,

        -- timestamps
        trip_start_timestamp,
        trip_end_timestamp,

        -- measures
        trip_seconds,
        trip_miles,
        fare,
        tips,
        tolls,
        extras,
        trip_total,

        -- attributes
        payment_type,
        company,
        pickup_community_area,
        dropoff_community_area

    from source

)

select * from renamed

