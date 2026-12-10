-- Every company in the raw export ends up scored once, whatever its spelling.
select distinct {{ clean_domain('r.website') }} as domain
from {{ ref('raw_accounts') }} r
left join {{ ref('account_scores') }} s
    on {{ clean_domain('r.website') }} = s.domain
where r.dataset = '{{ var("dataset") }}'
  and s.domain is null
