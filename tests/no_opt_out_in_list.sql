-- Nobody who asked to be left alone is the person to write to, however
-- the opt-out was recorded.
select w.domain, w.best_contact_email
from {{ ref('weekly_list') }} w
left join {{ ref('stg_contacts') }} c on w.best_contact_email = c.email
left join {{ ref('stg_touches') }} t on w.best_contact_email = t.email and t.outcome = 'opt_out'
where c.email_status = 'opted_out' or t.touch_id is not null
