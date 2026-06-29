{{
    config(
        materialized='table',
        description='Per-site performance scorecard — used for governance reporting and SLA tracking'
    )
}}

with enriched as (
    select * from {{ ref('int_network_events_enriched') }}
),

site_scores as (
    select
        site_id,
        site_name,
        market,
        region,
        site_type,
        technology,
        vendor,
        deployment_date,
        days_since_deployment,

        count(*)                                            as total_events,
        round(avg(throughput_mbps), 2)                     as avg_throughput_mbps,
        round(avg(latency_ms), 2)                          as avg_latency_ms,
        round(avg(availability_pct), 4)                    as avg_availability_pct,
        round(avg(error_rate_pct), 4)                      as avg_error_rate_pct,

        -- SLA compliance: availability >= 99.9%
        round(
            100.0 * sum(case when availability_pct >= 99.9 then 1 else 0 end) / count(*),
            1
        ) as sla_compliance_pct,

        -- Composite score (weighted index 0-100)
        round(
            (
                least(avg(throughput_mbps) / 1000.0, 1.0) * 40 +
                (1 - least(avg(latency_ms) / 50.0, 1.0)) * 30 +
                (avg(availability_pct) / 100.0) * 30
            ) * 100,
            1
        ) as composite_score,

        -- Grade
        case
            when round((
                least(avg(throughput_mbps) / 1000.0, 1.0) * 40 +
                (1 - least(avg(latency_ms) / 50.0, 1.0)) * 30 +
                (avg(availability_pct) / 100.0) * 30
            ) * 100, 1) >= 90 then 'A'
            when round((
                least(avg(throughput_mbps) / 1000.0, 1.0) * 40 +
                (1 - least(avg(latency_ms) / 50.0, 1.0)) * 30 +
                (avg(availability_pct) / 100.0) * 30
            ) * 100, 1) >= 75 then 'B'
            when round((
                least(avg(throughput_mbps) / 1000.0, 1.0) * 40 +
                (1 - least(avg(latency_ms) / 50.0, 1.0)) * 30 +
                (avg(availability_pct) / 100.0) * 30
            ) * 100, 1) >= 60 then 'C'
            else 'D'
        end as performance_grade

    from enriched
    group by 1, 2, 3, 4, 5, 6, 7, 8, 9
)

select * from site_scores
order by composite_score desc
