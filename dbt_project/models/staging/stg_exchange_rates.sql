with source as (
    select * from {{ ref('raw_exchange_rates') }}
),

-- Keep only the earliest rate per day per currency pair (morning rate)
deduplicated as (
    select
        date as rate_date,
        source_currency,
        target_currency,
        cast(rate as decimal(18,6)) as rate,
        cast(updated_at as timestamp) as updated_at,
        row_number() over (
            partition by date, source_currency, target_currency
            order by updated_at asc
        ) as rn
    from source
),

final as (
    select
        -- Create a surrogate key for the rate
        rate_date || '_' || source_currency || '_' || target_currency as rate_id,
        rate_date,
        source_currency,
        target_currency,
        rate,
        updated_at as valid_from
    from deduplicated
    where rn = 1
)

select * from final
