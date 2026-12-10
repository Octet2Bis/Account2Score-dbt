-- The weekly list never holds more accounts than the weekly capacity.
select count(*) as listed
from {{ ref('weekly_list') }}
having count(*) > {{ var("weekly_capacity") }}
