# sql-account-scoring

Work in progress. A weekly list of companies to contact, built in SQL: a profile gate first (country, size, industry, work mode), then a ranking on recent events (funding, a new go-to-market leader, a tool change, open roles), then timing rules (cool-down after a touch, conversation going, recent decline, layoffs or acquisition). The result goes back to the CRM as a few properties per company.

Only fictional data is used in this repository.

## Status

| Step | State |
|---|---|
| Fictional data: companies exported several times, contacts, signals, job posts, touches | done |
| Models (dbt on DuckDB): staging, fit gate, engagement, timing rules, weekly list | done |
| Data tests on keys, accepted values and the rules the list must respect | done |
| CRM update holding only the companies that changed (HubSpot batch format, written to a file) | done; not sent to a CRM |
| Offline evaluation on a held-out set, against a CRM view sorted by latest activity | done: results and the differences found in [docs/evaluation.md](docs/evaluation.md) |

## Run

Requires Python 3.10 or later.

```sh
python -m venv .venv && . .venv/bin/activate   # Windows: .venv\Scripts\activate
pip install -r requirements.txt
python fixtures/build.py                        # write seeds/ and fixtures/labels/ from the fixture sets
dbt build --profiles-dir .                      # load the seeds, build the models, run the data tests
python scripts/evaluate.py                      # compare with the labels (--set holdout for the held-out set)
python scripts/crm_sync.py                      # write out/crm_batch.json with the companies that changed
```

The database is a local file, `target/scoring.duckdb`. To read the list:

```sh
python -c "import duckdb; print(duckdb.connect('target/scoring.duckdb').sql('select * from weekly_list'))"
```

Every threshold (sizes, industries, half-lives, cool-down, weekly capacity) is a `var` in `dbt_project.yml`, and can be changed for one run: `dbt build --profiles-dir . --vars '{weekly_capacity: 10}'`.

## Layout

- `fixtures/world.py`: how a fictional account is described, and the scoring date
- `fixtures/dev.py`: the main set of accounts, with a label and a note each
- `fixtures/holdout.py`: the held-out set, kept apart for the evaluation
- `fixtures/build.py`: writes the raw exports to `seeds/` and the labels to `fixtures/labels/`
- `seeds/`: raw exports as dbt seeds, plus the country reference and the other ways countries are written
- `models/staging/`, `models/intermediate/`, `models/marts/`: the SQL
- `macros/helpers.sql`: domain cleaning, ages, decay
- `tests/`: rules the weekly list must always respect
- `scripts/evaluate.py`: scores a set and compares it with its labels and with the comparison view
- `scripts/crm_sync.py`: the CRM update, only for companies that changed
- `docs/labelling.md`: how accounts are labelled
- `docs/model.md`: what each model does, and the order of the rules
- `docs/evaluation.md`: how the evaluation is made, and the results
