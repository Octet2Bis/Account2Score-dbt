-- Engagement: recent events at the company, each worth its weight and
-- halved every half-life. Layoffs and acquisitions are not weighted:
-- they put the account on hold (see account_scores).
{% set weights = var("signal_weights") %}
with signal_points as (
    select
        domain,
        signal_type,
        age_days,
        case signal_type
            {% for kind, weight in weights.items() %}
            when '{{ kind }}' then {{ decayed(weight, 'age_days', var("half_life_days")) }}
            {% endfor %}
            else 0
        end as points
    from {{ ref('stg_signals') }}
    where age_days <= {{ var("max_signal_age_days") }}
),

role_points as (
    select
        domain,
        {{ decayed(var("open_role_weight"), 'age_days', var("open_role_half_life_days")) }} as points,
        row_number() over (partition by domain order by age_days) as n
    from {{ ref('stg_job_posts') }}
    where is_open
      and is_target_function
      and age_days <= {{ var("max_open_role_age_days") }}
),

signals as (
    select
        domain,
        sum(points) as signal_points,
        string_agg(
            case signal_type
                when 'new_gtm_leader' then 'new go-to-market leader'
                when 'tech_change' then 'tool change'
                else replace(signal_type, '_', ' ')
            end || ' ' || age_days || ' days ago',
            ', ' order by age_days)
            filter (where points > 0) as signal_reasons,
        min(age_days) filter (where signal_type = 'layoffs') as days_since_layoffs,
        min(age_days) filter (where signal_type = 'acquisition') as days_since_acquisition
    from signal_points
    group by domain
),

roles as (
    select
        domain,
        sum(points) filter (where n <= {{ var("max_open_roles_counted") }}) as role_points,
        count(*) as open_target_roles
    from role_points
    group by domain
)

select
    coalesce(s.domain, r.domain) as domain,
    coalesce(s.signal_points, 0) as signal_points,
    coalesce(r.role_points, 0) as role_points,
    round(coalesce(s.signal_points, 0) + coalesce(r.role_points, 0), 1) as engagement_score,
    coalesce(r.open_target_roles, 0) as open_target_roles,
    s.signal_reasons,
    s.days_since_layoffs,
    s.days_since_acquisition
from signals s
full outer join roles r on s.domain = r.domain
