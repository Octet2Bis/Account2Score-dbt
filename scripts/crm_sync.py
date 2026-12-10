"""Turn crm_export into a CRM update that holds only what changed.

    python scripts/crm_sync.py            # write out/crm_batch.json, nothing is sent
    python scripts/crm_sync.py --commit   # same, then record the batch as sent in out/crm_state.json

The batch follows the shape of HubSpot's batch upsert for companies
(POST /crm/v3/objects/companies/batch/upsert), split into chunks of 100
inputs. Upsert needs a property with unique values to match on, and
HubSpot's own `domain` property does not enforce that, so each company is
keyed by `account_key`, a custom property set to unique values that holds
the clean domain. This script writes the file only; it holds no key and
calls no API. The custom properties it uses (account_key, account_status,
account_score, ...) have to exist in the CRM first.

A company whose values did not change since the last committed batch is
left out, so a weekly run touches only the accounts that moved.
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

import duckdb

ROOT = Path(__file__).resolve().parent.parent
DB = ROOT / "target" / "scoring.duckdb"
OUT = ROOT / "out"
STATE = OUT / "crm_state.json"
BATCH = OUT / "crm_batch.json"
CHUNK = 100
ID_PROPERTY = "account_key"
PROPS = ["name", "account_status", "account_score", "account_weekly_rank",
         "account_reason", "account_scored_on"]


def as_text(value) -> str:
    # CRM properties travel as strings; an empty rank clears the field.
    return "" if value is None else str(value)


def current_rows(db: Path) -> dict[str, dict[str, str]]:
    con = duckdb.connect(str(db), read_only=True)
    cur = con.execute(f"select domain, {', '.join(PROPS)} from crm_export order by domain")
    rows = {r[0]: {p: as_text(v) for p, v in zip(PROPS, r[1:])} for r in cur.fetchall()}
    con.close()
    return rows


def changed(rows: dict[str, dict[str, str]], state: dict[str, dict[str, str]]) -> dict:
    # account_scored_on changes every week; it alone does not make a row worth sending.
    def key(props: dict[str, str]) -> dict[str, str]:
        return {k: v for k, v in props.items() if k != "account_scored_on"}
    return {d: p for d, p in rows.items() if d not in state or key(state[d]) != key(p)}


def batch_for(rows: dict[str, dict[str, str]]) -> list[dict]:
    inputs = [{"idProperty": ID_PROPERTY, "id": d,
               "properties": {ID_PROPERTY: d, "domain": d, **p}}
              for d, p in sorted(rows.items())]
    return [{"inputs": inputs[i:i + CHUNK]} for i in range(0, len(inputs), CHUNK)]


def main() -> int:
    p = argparse.ArgumentParser()
    p.add_argument("--commit", action="store_true", help="record the batch as sent")
    p.add_argument("--db", type=Path, default=DB)
    p.add_argument("--state", type=Path, default=STATE)
    p.add_argument("--out", type=Path, default=BATCH)
    args = p.parse_args()

    rows = current_rows(args.db)
    state = json.loads(args.state.read_text(encoding="utf-8")) if args.state.exists() else {}
    todo = changed(rows, state)
    chunks = batch_for(todo)
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text(json.dumps(chunks, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"{len(todo)} of {len(rows)} companies changed; batch written to {args.out}")
    if args.commit:
        state.update(todo)
        args.state.write_text(json.dumps(state, indent=2, ensure_ascii=False, sort_keys=True) + "\n",
                              encoding="utf-8")
        print(f"state recorded in {args.state}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
