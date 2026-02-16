with source as (
    select * from {{ ref('raw_accounts') }}
),

cleaned as (
    select
        account_id,
        company_name,
        currency as account_currency,
        cast(created_at as timestamp) as created_at,
        status,
        true as is_valid_account
    from source
    where account_id is not null
)

select * from cleaned
