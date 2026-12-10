-- Comparison point: what a CRM view sorted by latest activity gives.
-- Customers and disqualified companies are filtered, as a CRM view would;
-- no profile gate, no timing rules, no contact check. Same cleaned domains,
-- so that only the decision rules differ.
with activity as (
    select domain, signal_date as happened_on from {{ ref('stg_signals') }}
    union all
    select domain, posted_on from {{ ref('stg_job_posts') }} where is_open
)

select
    row_number() over (order by max(x.happened_on) desc, a.domain) as baseline_rank,
    a.domain,
    a.name,
    max(x.happened_on) as last_activity_on
from {{ ref('stg_accounts') }} a
join activity x on a.domain = x.domain
where a.lifecycle not in ('customer', 'disqualified')
group by a.domain, a.name
qualify baseline_rank <= {{ var("weekly_capacity") }}
