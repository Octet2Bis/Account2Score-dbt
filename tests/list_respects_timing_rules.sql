-- Nothing in the list was touched inside the cool-down, declined recently,
-- or is out of profile.
select s.domain
from {{ ref('account_scores') }} s
join {{ ref('int_account_fit') }} f using (domain)
left join {{ ref('int_account_touches') }} t using (domain)
where s.status = 'contact_this_week'
  and (
      not f.is_fit
      or t.days_since_last_touch < {{ var("cooldown_days") }}
      or t.days_since_decline <= {{ var("decline_block_days") }}
  )
