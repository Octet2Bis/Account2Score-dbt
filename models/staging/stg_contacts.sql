select
    contact_id,
    {{ clean_domain('website') }} as domain,
    trim(full_name) as full_name,
    trim(title) as title,
    lower(trim(email)) as email,
    lower(trim(email_status)) as email_status,
    regexp_matches(lower(title), '{{ var("decision_titles") }}')
        and regexp_matches(lower(title), '{{ var("decision_functions") }}') as is_decision_maker
from {{ ref('raw_contacts') }}
where dataset = '{{ var("dataset") }}'
