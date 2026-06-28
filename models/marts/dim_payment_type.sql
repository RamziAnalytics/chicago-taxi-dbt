with payment_types as (

    select distinct
        payment_type
    from {{ ref('stg_taxi_trips') }}
    where payment_type is not null

),

final as (

    select
        {{ dbt_utils.generate_surrogate_key(['payment_type']) }} as payment_type_key,
        payment_type
    from payment_types

)

select * from final
