{{
    config(
        materialized='view',
        description='Enriched network events joined with site metadata. Only VALID DQ events included.'
    )
}}

with events as (
    select * from {{ ref('stg_network_events') }}
    where dq_status = 'VALID'
),

sites as (
    select * from {{ ref('stg_sites') }}
),

joined as (
    select
        e.event_id,
        e.event_timestamp,
        date_trunc('hour', e.event_timestamp)  as event_hour,
        date_trunc('day', e.event_timestamp)   as event_date,

        -- Site attributes
        e.site_id,
        s.site_name,
        e.market,
        s.region,
        s.site_type,
        s.latitude,
        s.longitude,
        s.deployment_date,
        s.days_since_deployment,

        -- Network attributes
        e.technology,
        e.vendor,

        -- KPIs
        e.throughput_mbps,
        e.latency_ms,
        e.availability_pct,
        e.error_rate_pct,

        -- Performance tier classification
        case
            when e.throughput_mbps >= 800 and e.latency_ms <= 5
                then 'PREMIUM'
            when e.throughput_mbps >= 500 and e.latency_ms <= 15
                then 'STANDARD'
            else 'BELOW_TARGET'
        end as performance_tier

    from events e
    left join sites s on e.site_id = s.site_id
)

select * from joined
