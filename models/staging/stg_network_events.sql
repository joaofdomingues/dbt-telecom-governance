{{
    config(
        materialized='view',
        description='Staged network events with type casting, null handling, and inline DQ flags'
    )
}}

with source as (
    select * from {{ ref('raw_network_events') }}
),

renamed_and_cast as (
    select
        event_id,
        site_id,
        market,
        technology,
        cast(timestamp as timestamp)               as event_timestamp,
        cast(kpi_throughput_mbps as double)        as throughput_mbps,
        cast(kpi_latency_ms as double)             as latency_ms,
        cast(kpi_availability_pct as double)       as availability_pct,
        cast(kpi_error_rate_pct as double)         as error_rate_pct,
        vendor,
        cast(loaded_at as timestamp)               as loaded_at,

        -- Data quality flags
        case when kpi_throughput_mbps is null then true else false end    as is_throughput_null,
        case when cast(kpi_throughput_mbps as double) < 0 then true else false end as is_throughput_negative,
        case when cast(kpi_availability_pct as double) < 90 then true else false end as is_availability_degraded,
        case when cast(kpi_error_rate_pct as double) > 5 then true else false end   as is_high_error_rate,

        -- Composite DQ status
        case
            when kpi_throughput_mbps is null             then 'MISSING_DATA'
            when cast(kpi_throughput_mbps as double) < 0 then 'INVALID_VALUE'
            when cast(kpi_availability_pct as double) < 90 then 'DEGRADED'
            when cast(kpi_error_rate_pct as double) > 5  then 'HIGH_ERROR_RATE'
            else 'VALID'
        end as dq_status

    from source
)

select * from renamed_and_cast
