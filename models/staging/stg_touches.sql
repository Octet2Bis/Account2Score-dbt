-- Touches are logged by email address; the contact gives the company.
select
    t.touch_id,
    lower(trim(t.email)) as email,
    c.domain,
    t.touched_on,
    {{ days_before_as_of('t.touched_on') }} as age_days,
    lower(trim(t.channel)) as channel,
    lower(trim(t.outcome)) as outcome
from {{ ref('raw_touches') }} t
left join {{ ref('stg_contacts') }} c
    on lower(trim(t.email)) = c.email
where t.dataset = '{{ var("dataset") }}'
  and t.touched_on <= {{ as_of() }}
