{{
    config(
        materialized='table',
        description='Data quality audit log — tracks all DQ issues per load batch for governance reporting'
    )
}}

with all_events as (
    select * from {{ ref('stg_network_events') }}
),

quality_summary as (
    select
        cast(event_timestamp as date)           as event_date,
        market,
        technology,

        count(*)                                as total_records,
        sum(case when dq_status = 'VALID' then 1 else 0 end)          as valid_count,
        sum(case when dq_status = 'MISSING_DATA' then 1 else 0 end)   as missing_data_count,
        sum(case when dq_status = 'INVALID_VALUE' then 1 else 0 end)  as invalid_value_count,
        sum(case when dq_status = 'DEGRADED' then 1 else 0 end)       as degraded_count,
        sum(case when dq_status = 'HIGH_ERROR_RATE' then 1 else 0 end) as high_error_rate_count,

        round(
            100.0 * sum(case when dq_status = 'VALID' then 1 else 0 end) / count(*),
            2
        ) as data_quality_score,

        case
            when round(100.0 * sum(case when dq_status = 'VALID' then 1 else 0 end) / count(*), 2) >= 95
                then 'PASS'
            when round(100.0 * sum(case when dq_status = 'VALID' then 1 else 0 end) / count(*), 2) >= 80
                then 'WARNING'
            else 'FAIL'
        end as dq_gate_status,

        current_timestamp as audit_run_at

    from all_events
    group by 1, 2, 3
)

select * from quality_summary
order by event_date, market
