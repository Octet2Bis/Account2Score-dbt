select
    p.post_id,
    {{ clean_domain('p.website') }} as domain,
    trim(p.title) as title,
    lower(trim(p.work_mode)) as work_mode,
    c.code as country_code,
    coalesce(c.in_europe, false) as in_europe,
    p.posted_on,
    p.closed_on,
    {{ days_before_as_of('p.posted_on') }} as age_days,
    (p.closed_on is null or p.closed_on > {{ as_of() }}) as is_open,
    regexp_matches(lower(p.title), '{{ var("target_functions") }}') as is_target_function
from {{ ref('raw_job_posts') }} p
left join {{ ref('ref_countries') }} c
    on upper(trim(p.country)) = c.code
    or lower(trim(p.country)) = lower(c.name)
where p.dataset = '{{ var("dataset") }}'
  and p.posted_on <= {{ as_of() }}
