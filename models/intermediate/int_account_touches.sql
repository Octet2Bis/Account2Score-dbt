select
    domain,
    count(*) as touches,
    min(age_days) as days_since_last_touch,
    min(age_days) filter (where outcome = 'reply_positive') as days_since_positive_reply,
    min(age_days) filter (where outcome = 'reply_negative') as days_since_decline
from {{ ref('stg_touches') }}
where domain is not null
group by domain
