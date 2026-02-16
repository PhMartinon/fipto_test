with transactions as (
    select * from {{ ref('stg_transactions') }}
),

exchange_rates as (
    select * from {{ ref('stg_exchange_rates') }}
),

-- Get rates to EUR for each currency
eur_rates as (
    select
        rate_date,
        source_currency,
        rate as rate_to_eur
    from exchange_rates
    where target_currency = 'EUR'
),

-- Fill forward rates for missing dates (weekends)
-- Using a simple approach: join on closest prior date
rates_with_fill as (
    select
        t.transaction_id,
        t.transaction_date,
        t.source_currency,
        coalesce(
            r.rate_to_eur,
            -- Fallback: get most recent rate before transaction date
            (
                select r2.rate_to_eur
                from eur_rates r2
                where r2.source_currency = t.source_currency
                  and r2.rate_date <= t.transaction_date
                order by r2.rate_date desc
                limit 1
            )
        ) as rate_to_eur
    from transactions t
    left join eur_rates r
        on t.source_currency = r.source_currency
        and t.transaction_date = r.rate_date
),

final as (
    select
        t.transaction_id,
        t.account_id,
        t.transaction_date,
        t.amount_original,
        t.source_currency,
        t.target_currency,
        -- Convert to EUR
        case
            when t.source_currency = 'EUR' then t.amount_original
            else round(t.amount_original * coalesce(r.rate_to_eur, 1), 2)
        end as amount_eur,
        t.final_status,
        t.created_at,
        t.completed_at,
        t.processing_time_minutes
    from transactions t
    left join rates_with_fill r on t.transaction_id = r.transaction_id
)

select * from final
