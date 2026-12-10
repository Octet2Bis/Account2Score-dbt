# Models

dbt on DuckDB. Every rule reads its threshold from `vars` in `dbt_project.yml`; nothing is hard-coded in the SQL.

```mermaid
flowchart LR
    subgraph seeds
        RA[raw_accounts]
        RC[raw_contacts]
        RS[raw_signals]
        RJ[raw_job_posts]
        RT[raw_touches]
        CO[ref_countries + aliases]
    end
    subgraph staging
        SL[stg_country_lookup]
        SA[stg_accounts]
        SC[stg_contacts]
        SS[stg_signals]
        SJ[stg_job_posts]
        ST[stg_touches]
    end
    subgraph intermediate
        IF[int_account_fit]
        IS[int_account_signals]
        IC[int_account_contacts]
        IT[int_account_touches]
    end
    subgraph marts
        AS[account_scores]
        WL[weekly_list]
        CE[crm_export]
        BL[baseline_list]
    end
    RA --> SA
    CO --> SL
    SL --> SA
    SL --> SJ
    RC --> SC
    RS --> SS
    RJ --> SJ
    RT --> ST
    SC --> ST
    SA --> IF
    SJ --> IF
    SS --> IS
    SJ --> IS
    SC --> IC
    ST --> IC
    ST --> IT
    IF --> AS
    IS --> AS
    IC --> AS
    IT --> AS
    AS --> WL
    AS --> CE
    SA --> BL
    SS --> BL
    SJ --> BL
```

## Staging

| Model | What it does |
|---|---|
| `stg_accounts` | Domain as key (no scheme, no `www.`, no path, lower case). Rows of the same company are merged: for each field, the value of the most complete row (on a tie, the first account id). A customer or disqualified row wins over the others. |
| `stg_country_lookup` | Every way a country is written (code, English name, local or French name, `UK`), mapped to one code. |
| `stg_contacts` | Email in lower case; `is_decision_maker` when the title has both a seniority word and a go-to-market function word, in English or French. |
| `stg_signals`, `stg_job_posts` | Age in days at the scoring date; for posts, open or closed, whether the title is a target function, and the work mode read from the words used (`Remote (EU)` is remote). Industries written another way (`software`) are mapped through `industry_aliases`. Events dated after the scoring date are ignored. |
| `stg_touches` | Linked to the company through the contact's email. |

## Intermediate

| Model | What it does |
|---|---|
| `int_account_fit` | Country, size, industry, work mode, lifecycle. Returns `is_fit`, the blockers in words (a country that cannot be read is "country unknown", not "outside Europe"), and notes (size unknown, remote only through an open role). |
| `int_account_signals` | Engagement score: each funding, new leader or tool change is worth its weight, halved every 28 days, ignored after 120 days. Open target roles add their own weight, halved every 30 days, at most two counted, ignored after 90 days. Layoffs and acquisitions are kept apart as holds. |
| `int_account_contacts` | Reachable decision makers (an opt-out or a bounce logged as a touch counts even if the contact record was not updated), whether every contact opted out, and the person to write to. |
| `int_account_touches` | Days since the last touch, the last positive reply and the last decline. |

## Marts

`account_scores` applies the rules in this order, the first that applies giving the status and the reason:

1. Out of the target → `excluded`, with the blockers.
2. Every contact opted out → `excluded`.
3. Declined in the last 180 days → `excluded`.
4. Layoffs or acquisition in the last 90 days → `later`.
5. Positive reply in the last 30 days → `later` (conversation going).
6. Touched in the last 14 days → `later`.
7. No reachable decision maker → `later`.
8. Engagement under 20 → `later` (no recent reason).
9. Otherwise ranked by engagement; the first 15 → `contact_this_week`, the others → `later` (over capacity).

`weekly_list` is the list itself, with the person to write to. `crm_export` is what goes back to the CRM, one row per company keyed by domain.

## Data tests

`models/schema.yml` checks keys, accepted values and links between models. `tests/` holds the rules the list must always respect: no more than the weekly capacity, nothing out of the target or inside the cool-down, nobody who opted out, every raw company scored once, ranks in score order.
