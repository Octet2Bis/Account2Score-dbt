-- One row per company domain. Several tools export the same company with
-- different spellings; the most complete row wins field by field.
with raw as (
    select
        a.account_id,
        {{ clean_domain('a.website') }} as domain,
        nullif(trim(a.name), '') as name,
        c.code as country_code,
        coalesce(c.in_europe, false) as in_europe,
        a.employees,
        {{ clean_industry('a.industry') }} as industry,
        nullif(replace(lower(trim(a.remote_policy)), ' ', '_'), 'unknown') as remote_policy,
        lower(trim(a.lifecycle)) as lifecycle
    from {{ ref('raw_accounts') }} a
    left join {{ ref('stg_country_lookup') }} c
        on lower(trim(a.country)) = c.written
    where a.dataset = '{{ var("dataset") }}'
),

scored as (
    select
        *,
        (industry is not null)::int
            + (employees is not null)::int
            + (remote_policy is not null)::int
            + (country_code is not null)::int as completeness,
        -- ties on completeness go to the first account id, so the merge gives the same row every run
        row_number() over (partition by domain order by account_id) as id_order
    from raw
)

select
    domain,
    arg_max(account_id, (completeness, -id_order)) as account_id,
    arg_max(name, (completeness, -id_order)) filter (where name is not null) as name,
    arg_max(country_code, (completeness, -id_order)) filter (where country_code is not null) as country_code,
    bool_or(in_europe) as in_europe,
    arg_max(employees, (completeness, -id_order)) filter (where employees is not null) as employees,
    arg_max(industry, (completeness, -id_order)) filter (where industry is not null) as industry,
    arg_max(remote_policy, (completeness, -id_order)) filter (where remote_policy is not null) as remote_policy,
    -- the strongest lifecycle wins: a customer stays a customer whatever the other rows say
    case
        when bool_or(lifecycle = 'customer') then 'customer'
        when bool_or(lifecycle = 'disqualified') then 'disqualified'
        when bool_or(lifecycle = 'contacted') then 'contacted'
        else 'new'
    end as lifecycle,
    count(*) as raw_rows
from scored
where domain is not null
group by domain
