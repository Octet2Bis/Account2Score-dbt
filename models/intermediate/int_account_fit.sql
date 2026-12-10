-- Profile gate. An account either fits or it does not; the reasons are
-- kept so the list can be read and challenged.
with remote_roles as (
    select domain, true as has_remote_role_in_europe
    from {{ ref('stg_job_posts') }}
    where is_open
      and is_target_function
      and work_mode = 'remote'
      and in_europe
      and age_days <= {{ var("max_open_role_age_days") }}
    group by domain
),

checks as (
    select
        a.*,
        coalesce(r.has_remote_role_in_europe, false) as has_remote_role_in_europe,
        case
            when a.country_code is null then 'country unknown'
            when not a.in_europe then 'outside Europe'
        end as b_country,
        case
            when a.employees < {{ var("min_employees") }} then 'too small'
            when a.employees > {{ var("max_employees") }} then 'too large'
        end as b_size,
        case
            when a.industry is null or a.industry not in {{ sql_list(var("target_industries")) }}
            then 'industry out of profile'
        end as b_industry,
        case
            when coalesce(a.remote_policy, '') not in {{ sql_list(var("remote_policies")) }}
             and not coalesce(r.has_remote_role_in_europe, false)
            then 'not remote'
        end as b_remote,
        case a.lifecycle
            when 'customer' then 'already a customer'
            when 'disqualified' then 'disqualified'
        end as b_lifecycle
    from {{ ref('stg_accounts') }} a
    left join remote_roles r on a.domain = r.domain
)

select
    domain,
    account_id,
    name,
    country_code,
    employees,
    industry,
    remote_policy,
    lifecycle,
    raw_rows,
    has_remote_role_in_europe,
    concat_ws('; ', b_lifecycle, b_country, b_size, b_industry, b_remote) as fit_blockers,
    coalesce(b_lifecycle, b_country, b_size, b_industry, b_remote) is null as is_fit,
    concat_ws('; ',
        case when employees is null then 'size unknown' end,
        case when coalesce(remote_policy, '') not in {{ sql_list(var("remote_policies")) }}
             then 'remote through an open role only' end
    ) as fit_notes
from checks
