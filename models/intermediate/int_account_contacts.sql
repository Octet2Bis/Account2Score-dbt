-- Who can be reached at each company, and who should be.
-- An opt-out or a bounce logged as a touch counts even when the contact
-- record was not updated.
with touch_status as (
    select
        email,
        bool_or(outcome = 'opt_out') as opted_out_by_touch,
        bool_or(outcome = 'bounce') as bounced_by_touch
    from {{ ref('stg_touches') }}
    group by email
),

contacts as (
    select
        c.* exclude (email_status),
        case
            when c.email_status = 'opted_out' or t.opted_out_by_touch then 'opted_out'
            when c.email_status = 'bounced' or t.bounced_by_touch then 'bounced'
            else c.email_status
        end as email_status
    from {{ ref('stg_contacts') }} c
    left join touch_status t on c.email = t.email
),

ranked as (
    select
        *,
        (email_status = 'ok') as is_reachable,
        row_number() over (
            partition by domain
            order by (email_status = 'ok' and is_decision_maker) desc,
                     is_decision_maker desc,
                     contact_id
        ) as pick
    from contacts
)

select
    domain,
    count(*) as contacts,
    count(*) filter (where is_reachable and is_decision_maker) as reachable_decision_makers,
    count(*) filter (where is_reachable) as reachable_contacts,
    bool_and(email_status = 'opted_out') as all_opted_out,
    max(full_name) filter (where pick = 1) as best_contact_name,
    max(title) filter (where pick = 1) as best_contact_title,
    max(email) filter (where pick = 1 and is_reachable and is_decision_maker) as best_contact_email
from ranked
group by domain
