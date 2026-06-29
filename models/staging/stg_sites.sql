{{
    config(
        materialized='view',
        description='Staged site dimension with boolean casting and derived fields'
    )
}}

with source as (
    select * from {{ ref('raw_sites') }}
),

cleaned as (
    select
        site_id,
        site_name,
        market,
        region,
        cast(latitude as double)      as latitude,
        cast(longitude as double)     as longitude,
        site_type,
        cast(deployment_date as date) as deployment_date,
        case when lower(cast(is_active as varchar)) = 'true' then true else false end as is_active,
        datediff('day', cast(deployment_date as date), current_date) as days_since_deployment
    from source
)

select * from cleaned
