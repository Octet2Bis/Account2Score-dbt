-- Properties sent back to the CRM, one row per company, keyed by domain.
-- scripts/crm_sync.py keeps only the rows that changed since the last committed batch.
select
    domain,
    name,
    status as account_status,
    engagement_score as account_score,
    weekly_rank as account_weekly_rank,
    reason as account_reason,
    scored_on as account_scored_on
from {{ ref('account_scores') }}
