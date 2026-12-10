-- A lower rank never has a higher score than the account before it.
select weekly_rank
from (
    select weekly_rank, engagement_score,
           lag(engagement_score) over (order by weekly_rank) as previous_score
    from {{ ref('weekly_list') }}
)
where engagement_score > previous_score
