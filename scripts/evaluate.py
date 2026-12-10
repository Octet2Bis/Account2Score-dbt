"""Score one fixture set and compare the result with its labels.

    python scripts/evaluate.py                 # main set (dev): a replay of the cases the models were written with
    python scripts/evaluate.py --set holdout   # a held-out set
    python scripts/evaluate.py --set holdout --write   # also write the table into docs/evaluation.md

Runs `dbt build` on the set first, then reads the DuckDB file.
"""

from __future__ import annotations

import argparse
import csv
import json
import re
import subprocess
import sys
from pathlib import Path

import duckdb

ROOT = Path(__file__).resolve().parent.parent
DB = ROOT / "target" / "scoring.duckdb"
STATUS_TO_LABEL = {"contact_this_week": "contact", "later": "later", "excluded": "exclude"}
LABELS = ["contact", "later", "exclude"]


def run_dbt(dataset: str) -> None:
    cmd = ["dbt", "build", "--profiles-dir", str(ROOT), "--project-dir", str(ROOT),
           "--vars", json.dumps({"dataset": dataset}), "--quiet"]
    done = subprocess.run(cmd, cwd=ROOT)
    if done.returncode != 0:
        sys.exit(f"dbt build failed on set {dataset}")


def load_labels(dataset: str) -> dict[str, dict]:
    path = ROOT / "fixtures" / "labels" / f"{dataset}.csv"
    with path.open(encoding="utf-8") as f:
        return {row["domain"]: row for row in csv.DictReader(f)}


def evaluate(dataset: str) -> tuple[str, list[str]]:
    labels = load_labels(dataset)
    con = duckdb.connect(str(DB), read_only=True)
    scores = {d: (s, r) for d, s, r in con.execute(
        "select domain, status, reason from account_scores").fetchall()}
    baseline = {d for (d,) in con.execute("select domain from baseline_list").fetchall()}
    con.close()

    missing = sorted(set(labels) - set(scores))
    extra = sorted(set(scores) - set(labels))
    if missing or extra:
        sys.exit(f"domains differ between labels and scores: missing={missing} extra={extra}")

    decided = {d: STATUS_TO_LABEL[s] for d, (s, _) in scores.items()}
    n = len(labels)
    want = {d for d, row in labels.items() if row["label"] == "contact"}
    excl = {d for d, row in labels.items() if row["label"] == "exclude"}
    listed = {d for d, l in decided.items() if l == "contact"}

    def ratio(a: int, b: int) -> str:
        return f"{a}/{b}"

    rows = [
        ("Status right (contact / later / exclude)",
         ratio(sum(decided[d] == labels[d]["label"] for d in labels), n), "not attempted"),
        ("Accounts to contact that reach the list",
         ratio(len(want & listed), len(want)), ratio(len(want & baseline), len(want))),
        ("Accounts in the list that belong there",
         ratio(len(listed & want), len(listed)), ratio(len(baseline & want), len(baseline))),
        ("Accounts to exclude that reach the list",
         str(len(listed & excl)), str(len(baseline & excl))),
    ]

    lines = [f"Set `{dataset}`: {n} accounts.", "",
             "| Measure | Scoring | Latest-activity view |", "|---|---:|---:|"]
    lines += [f"| {a} | {b} | {c} |" for a, b, c in rows]
    lines += ["", "Statuses given by the scoring:", "",
              "| Label \\ status | contact | later | exclude |", "|---|---:|---:|---:|"]
    for want_label in LABELS:
        cells = [sum(1 for d in labels if labels[d]["label"] == want_label and decided[d] == got)
                 for got in LABELS]
        lines.append(f"| {want_label} | " + " | ".join(map(str, cells)) + " |")

    diffs = []
    for d in sorted(labels):
        if decided[d] != labels[d]["label"]:
            diffs.append(f"| `{d}` | {labels[d]['label']} | {decided[d]} | {scores[d][1]} | "
                         f"{labels[d]['note']} |")
    if diffs:
        lines += ["", "Differences:", "",
                  "| Account | Label | Scoring | Reason given | Label note |",
                  "|---|---|---|---|---|"] + diffs
    else:
        lines += ["", "No difference with the labels."]
    return "\n".join(lines), diffs


def write_section(dataset: str, text: str) -> None:
    path = ROOT / "docs" / "evaluation.md"
    doc = path.read_text(encoding="utf-8")
    start, end = f"<!-- results:{dataset}:start -->", f"<!-- results:{dataset}:end -->"
    block = f"{start}\n{text}\n{end}"
    if start in doc:
        doc = re.sub(re.escape(start) + r".*?" + re.escape(end), lambda _: block, doc, flags=re.S)
    else:
        doc = doc.rstrip("\n") + "\n\n" + block + "\n"
    path.write_text(doc, encoding="utf-8")


def main() -> int:
    p = argparse.ArgumentParser()
    p.add_argument("--set", default="dev")
    p.add_argument("--write", action="store_true")
    p.add_argument("--no-build", action="store_true", help="read the last build as it is")
    args = p.parse_args()
    if not args.no_build:
        run_dbt(args.set)
    text, _ = evaluate(args.set)
    print(text)
    if args.write:
        write_section(args.set, text)
    return 0


if __name__ == "__main__":
    sys.exit(main())
