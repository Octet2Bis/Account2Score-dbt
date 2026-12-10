# sql-account-scoring

Every Monday, the short list of companies an outbound team should contact: the ones that fit the target, have a recent reason to be contacted, and can be contacted now, each with the person to write to. Built in SQL with dbt on DuckDB.

## How it works

```mermaid
flowchart TD
    A["<b>Raw exports</b><br/>accounts · contacts · signals · job posts · past touches"] --> B["<b>Staging</b><br/>one row per company domain, countries and titles read"]
    B --> C["<b>Profile gate</b><br/>country · size · industry · remote work"]
    C -- "no" --> X["<b>Excluded</b><br/>with the reason"]
    C -- "yes" --> D["<b>Engagement score</b><br/>recent signals, worth half as much every 28 days"]
    D --> E["<b>Timing rules</b><br/>cool-down · conversation going · recent no · hold"]
    E -- "not now" --> L["<b>Later</b><br/>with the reason"]
    E -- "ready" --> F["<b>Weekly list</b><br/>top 15, with the person to write to"]
    F --> G["<b>CRM update</b><br/>only the companies that changed"]
    classDef out fill:#f3f3f3,stroke:#999,color:#333
    classDef key fill:#e3eefb,stroke:#2f6fd0,stroke-width:2px,color:#111
    class X,L out
    class F key
```

- **Profile gate**: a company outside the target never reaches the list, however strong its signals.
- **Engagement score**: funding, a new go-to-market leader, a change of CRM or automation tool, open roles in growth or revenue operations. Each signal loses half its weight every 28 days.
- **Timing rules**: no new outreach within 14 days of a touch, none while a conversation is going, none for 180 days after a no, none for 90 days after layoffs or an acquisition.
- Every threshold is a `var` in `dbt_project.yml`.

## Why

An outbound team usually has more companies in its CRM than it can contact in a week. A view sorted by latest activity mixes everything: companies outside the target, accounts contacted the day before, people who said no last month. This project splits the decision in three steps that each say why they keep or drop an account: does it fit, is there a reason now, is now a good time.

## Example output

The weekly list on the main fictional set (scoring date Monday 11 January 2027):

| Rank | Company | Reason | Score | Write to |
|---:|---|---|---:|---|
| 1 | Quillbase | 2 open roles | 59.7 | Head of Growth |
| 2 | Tamsin Health | tool change 15 days ago; 1 open role | 42.7 | Head of CRM |
| 3 | Pellam Market | funding 3 days ago | 37.1 | Head of Growth |
| 4 | Velmora | new go-to-market leader 5 days ago | 35.3 | Head of Growth |
| 5 | Birchway | new go-to-market leader 6 days ago | 34.5 | Head of Growth |

And some of the companies kept out, each with its reason:

| Company | Status | Reason |
|---|---|---|
| Calder Robotics | excluded | outside Europe |
| Juniper Books | excluded | already a customer |
| Larkspur | excluded | declined 60 days ago |
| Graylock Data | later | on hold: layoffs 20 days ago |
| Kestrel Finance | later | contacted 5 days ago |
| Moorfield | later | conversation going (reply 8 days ago) |
| Nimbus Lane | later | no reachable decision maker |

## Try it

Requires Python 3.10 or later.

```sh
python -m venv .venv && . .venv/bin/activate   # Windows: .venv\Scripts\Activate.ps1
pip install -r requirements.txt
python fixtures/build.py                        # write the fictional raw exports to seeds/
dbt build --profiles-dir .                      # build the models and the weekly list
python scripts/crm_sync.py                      # write out/crm_batch.json with the companies that changed
```

To read the list:

```sh
python -c "import duckdb; print(duckdb.connect('target/scoring.duckdb').sql('select * from weekly_list'))"
```

A threshold can be changed for one run: `dbt build --profiles-dir . --vars '{weekly_capacity: 10}'`.

## Inside

| Path | What it holds |
|---|---|
| `fixtures/` | the fictional accounts, and `build.py`, which writes them as raw exports |
| `seeds/` | raw exports as dbt seeds, with the country reference and its aliases |
| `models/staging/` | clean keys, one row per company, dates turned into ages |
| `models/intermediate/` | profile gate, engagement, contacts, touches |
| `models/marts/` | `account_scores`, `weekly_list`, `crm_export` |
| `macros/helpers.sql` | domain cleaning, ages, decay |
| `tests/` | rules the weekly list must always respect (capacity, cool-down, opt-outs, ranks in score order): the build stops if one is broken |
| `scripts/crm_sync.py` | the CRM update, in HubSpot's batch upsert format, written to a file to review before import |
| `docs/` | [targeting rules](docs/labelling.md), [models](docs/model.md) |

All companies, people and domains are fictional; domains end in `.example`.
