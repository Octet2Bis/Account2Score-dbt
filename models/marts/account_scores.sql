-- One row per company: a status, one reason in plain words, a score and a rank.
-- Statuses: contact_this_week | later | excluded. The first rule that applies wins.
with base as (
    select
        f.*,
        coalesce(s.engagement_score, 0) as engagement_score,
        coalesce(s.open_target_roles, 0) as open_target_roles,
        s.signal_reasons,
        s.days_since_layoffs,
        s.days_since_acquisition,
        coalesce(c.contacts, 0) as contacts,
        coalesce(c.reachable_decision_makers, 0) as reachable_decision_makers,
        coalesce(c.all_opted_out, false) as all_opted_out,
        c.best_contact_name,
        c.best_contact_title,
        c.best_contact_email,
        t.days_since_last_touch,
        t.days_since_positive_reply,
        t.days_since_decline
    from {{ ref('int_account_fit') }} f
    left join {{ ref('int_account_signals') }} s on f.domain = s.domain
    left join {{ ref('int_account_contacts') }} c on f.domain = c.domain
    left join {{ ref('int_account_touches') }} t on f.domain = t.domain
),

decided as (
    select
        *,
        case
            when not is_fit then 'excluded'
            when all_opted_out then 'excluded'
            when days_since_decline <= {{ var("decline_block_days") }} then 'excluded'
            when days_since_layoffs <= {{ var("hold_days") }} then 'later'
            when days_since_acquisition <= {{ var("hold_days") }} then 'later'
            when days_since_positive_reply <= {{ var("conversation_days") }} then 'later'
            when days_since_last_touch < {{ var("cooldown_days") }} then 'later'
            when reachable_decision_makers = 0 then 'later'
            when engagement_score < {{ var("hot_threshold") }} then 'later'
            else 'eligible'
        end as first_pass,
        case
            when not is_fit then fit_blockers
            when all_opted_out then 'every contact opted out'
            when days_since_decline <= {{ var("decline_block_days") }}
                then 'declined ' || days_since_decline || ' days ago'
            when days_since_layoffs <= {{ var("hold_days") }}
                then 'on hold: layoffs ' || days_since_layoffs || ' days ago'
            when days_since_acquisition <= {{ var("hold_days") }}
                then 'on hold: acquired ' || days_since_acquisition || ' days ago'
            when days_since_positive_reply <= {{ var("conversation_days") }}
                then 'conversation going (reply ' || days_since_positive_reply || ' days ago)'
            when days_since_last_touch < {{ var("cooldown_days") }}
                then 'contacted ' || days_since_last_touch || ' days ago'
            when reachable_decision_makers = 0 then 'no reachable decision maker'
            when engagement_score < {{ var("hot_threshold") }} then 'no recent reason'
        end as first_reason
    from base
),

ranked as (
    select
        *,
        case when first_pass = 'eligible' then
            row_number() over (
                partition by first_pass
                order by engagement_score desc, domain
            )
        end as weekly_rank
    from decided
)

select
    domain,
    account_id,
    name,
    country_code,
    employees,
    industry,
    remote_policy,
    lifecycle,
    case
        when first_pass = 'eligible' and weekly_rank <= {{ var("weekly_capacity") }}
            then 'contact_this_week'
        when first_pass = 'eligible' then 'later'
        else first_pass
    end as status,
    case
        when first_pass = 'eligible' and weekly_rank <= {{ var("weekly_capacity") }}
            then concat_ws('; ',
                signal_reasons,
                case
                    when open_target_roles = 1 then '1 open role'
                    when open_target_roles > 1 then open_target_roles || ' open roles'
                end)
        when first_pass = 'eligible' then 'over weekly capacity'
        else first_reason
    end as reason,
    case when first_pass = 'eligible' and weekly_rank <= {{ var("weekly_capacity") }}
         then weekly_rank end as weekly_rank,
    engagement_score,
    open_target_roles,
    fit_notes,
    reachable_decision_makers,
    best_contact_name,
    best_contact_title,
    best_contact_email,
    days_since_last_touch,
    raw_rows,
    {{ as_of() }} as scored_on
from ranked
