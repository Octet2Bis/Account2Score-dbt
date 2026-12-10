select
    p.post_id,
    {{ clean_domain('p.website') }} as domain,
    trim(p.title) as title,
    {{ clean_work_mode('p.work_mode') }} as work_mode,
    c.code as country_code,
    coalesce(c.in_europe, false) as in_europe,
    p.posted_on,
    p.closed_on,
    {{ days_before_as_of('p.posted_on') }} as age_days,
    (p.closed_on is null or p.closed_on > {{ as_of() }}) as is_open,
    regexp_matches(lower(p.title), '{{ var("target_functions") }}') as is_target_function
from {{ ref('raw_job_posts') }} p
left join {{ ref('stg_country_lookup') }} c
    on lower(trim(p.country)) = c.written
where p.dataset = '{{ var("dataset") }}'
  and p.posted_on <= {{ as_of() }}
