with source as (
    select * from {{ ref('raw_transactions') }}
),

-- Get the final state of each transaction (latest by updated_at)
deduplicated as (
    select
        transaction_id,
        account_id,
        cast(amount as decimal(18,2)) as amount,
        currency as source_currency,
        target_currency,
        status,
        cast(created_at as timestamp) as created_at,
        cast(updated_at as timestamp) as updated_at,
        row_number() over (
            partition by transaction_id
            order by updated_at desc
        ) as rn
    from source
),

-- Calculate processing time from first to last status update
processing_times as (
    select
        transaction_id,
        min(updated_at) as first_update,
        max(updated_at) as last_update
    from source
    group by transaction_id
),

final as (
    select
        d.transaction_id,
        d.account_id,
        d.amount as amount_original,
        d.source_currency,
        d.target_currency,
        d.status as final_status,
        d.created_at,
        d.updated_at as completed_at,
        cast(d.created_at as date) as transaction_date,
        -- Processing time in minutes
        round(
            (extract(epoch from p.last_update) - extract(epoch from p.first_update)) / 60
        ) as processing_time_minutes
    from deduplicated d
    left join processing_times p on d.transaction_id = p.transaction_id
    where d.rn = 1
)

select * from final
