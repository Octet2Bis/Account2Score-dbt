select
    signal_id,
    {{ clean_domain('website') }} as domain,
    lower(trim(signal_type)) as signal_type,
    signal_date,
    {{ days_before_as_of('signal_date') }} as age_days,
    detail
from {{ ref('raw_signals') }}
where dataset = '{{ var("dataset") }}'
  and signal_date <= {{ as_of() }}
