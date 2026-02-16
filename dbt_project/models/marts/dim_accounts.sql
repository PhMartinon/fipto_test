with accounts as (
    select * from {{ ref('stg_accounts') }}
),

-- Get orphan account IDs from transactions
orphan_accounts as (
    select distinct t.account_id
    from {{ ref('stg_transactions') }} t
    left join {{ ref('stg_accounts') }} a on t.account_id = a.account_id
    where a.account_id is null
),

-- Create placeholder records for orphan accounts
orphan_records as (
    select
        account_id,
        'Unknown Company (' || account_id || ')' as company_name,
        'EUR' as account_currency,  -- Default assumption
        null as created_at,
        'unknown' as status,
        false as is_valid_account
    from orphan_accounts
),

-- Combine real and placeholder accounts
final as (
    select
        account_id,
        company_name,
        account_currency,
        created_at,
        status,
        is_valid_account
    from accounts

    union all

    select
        account_id,
        company_name,
        account_currency,
        created_at,
        status,
        is_valid_account
    from orphan_records
)

select * from final
