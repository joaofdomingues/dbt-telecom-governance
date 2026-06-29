{{
    config(
        materialized='table',
        description='Hourly KPI aggregates by market and technology — primary reporting mart'
    )
}}

with base as (
    select * from {{ ref('int_network_events_enriched') }}
),

aggregated as (
    select
        event_hour,
        event_date,
        market,
        technology,
        region,

        -- Volume
        count(*)                                        as event_count,
        count(distinct site_id)                         as active_sites,

        -- Throughput
        round(avg(throughput_mbps), 2)                  as avg_throughput_mbps,
        round(min(throughput_mbps), 2)                  as min_throughput_mbps,
        round(max(throughput_mbps), 2)                  as max_throughput_mbps,
        round(percentile_cont(0.95) within group (order by throughput_mbps), 2) as p95_throughput_mbps,

        -- Latency
        round(avg(latency_ms), 2)                       as avg_latency_ms,
        round(min(latency_ms), 2)                       as min_latency_ms,
        round(max(latency_ms), 2)                       as max_latency_ms,

        -- Availability & errors
        round(avg(availability_pct), 4)                 as avg_availability_pct,
        round(avg(error_rate_pct), 4)                   as avg_error_rate_pct,

        -- Performance distribution
        sum(case when performance_tier = 'PREMIUM' then 1 else 0 end)       as premium_count,
        sum(case when performance_tier = 'STANDARD' then 1 else 0 end)      as standard_count,
        sum(case when performance_tier = 'BELOW_TARGET' then 1 else 0 end)  as below_target_count,

        round(
            100.0 * sum(case when performance_tier = 'PREMIUM' then 1 else 0 end) / count(*),
            1
        ) as premium_pct

    from base
    group by 1, 2, 3, 4, 5
)

select * from aggregated
order by event_hour, market
