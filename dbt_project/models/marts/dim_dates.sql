with date_spine as (
    -- Generate dates from min to max transaction date
    select
        cast(generate_series as date) as date_key
    from generate_series(
        date '2024-03-01',
        date '2024-03-31',
        interval '1 day'
    )
),

final as (
    select
        date_key,
        extract(year from date_key) as year,
        extract(month from date_key) as month,
        extract(day from date_key) as day,
        extract(dow from date_key) as day_of_week,
        strftime(date_key, '%A') as day_name,
        case when extract(dow from date_key) in (0, 6) then true else false end as is_weekend
    from date_spine
)

select * from final
