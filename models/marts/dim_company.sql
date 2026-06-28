with companies as (

    select distinct
        company
    from {{ ref('stg_taxi_trips') }}
    where company is not null

),

final as (

    select
        {{ dbt_utils.generate_surrogate_key(['company']) }} as company_key,
        company
    from companies

)

select * from final
