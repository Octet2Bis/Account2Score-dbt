-- The list for this week, in order.
select
    weekly_rank,
    name,
    domain,
    reason,
    engagement_score,
    best_contact_name,
    best_contact_title,
    best_contact_email,
    fit_notes
from {{ ref('account_scores') }}
where status = 'contact_this_week'
order by weekly_rank
