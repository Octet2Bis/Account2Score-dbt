"""Write the dbt seed files and the label files from the fixture sets.

    python fixtures/build.py           # write seeds/ and fixtures/labels/
    python fixtures/build.py --check   # fail if the written files are out of date

Raw rows are written the way several tools would export them: domains
with or without www, scheme or upper case, countries as codes or names,
emails in mixed case. Cleaning them is the job of the staging models.
"""

from __future__ import annotations

import csv
import importlib
import io
import sys
from pathlib import Path

from world import LABELS, Account, day, email_for

ROOT = Path(__file__).resolve().parent.parent
SEEDS = ROOT / "seeds"
LABEL_DIR = ROOT / "fixtures" / "labels"
SET_MODULES = ["dev", "holdout"]

COLUMNS = {
    "raw_accounts": ["account_id", "dataset", "name", "website", "country", "employees",
                     "industry", "remote_policy", "lifecycle"],
    "raw_contacts": ["contact_id", "dataset", "website", "full_name", "title", "email",
                     "email_status"],
    "raw_signals": ["signal_id", "dataset", "website", "signal_type", "signal_date", "detail"],
    "raw_job_posts": ["post_id", "dataset", "website", "title", "work_mode", "country",
                      "posted_on", "closed_on"],
    "raw_touches": ["touch_id", "dataset", "email", "touched_on", "channel", "outcome"],
}


def load_sets() -> list[tuple[str, list[Account]]]:
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    sets = []
    for name in SET_MODULES:
        try:
            module = importlib.import_module(name)
        except ModuleNotFoundError:
            continue
        sets.append((module.SET, module.CASES))
    return sets


def rows_for(dataset: str, cases: list[Account]) -> dict[str, list[dict]]:
    out: dict[str, list[dict]] = {k: [] for k in COLUMNS}
    ids = set()
    for a in cases:
        if a.id in ids:
            raise ValueError(f"duplicate case id {a.id}")
        ids.add(a.id)
        out["raw_accounts"].append(dict(
            account_id=a.id, dataset=dataset, name=a.name, website=a.domain,
            country=a.country, employees="" if a.employees is None else a.employees,
            industry=a.industry, remote_policy=a.remote, lifecycle=a.lifecycle))
        for n, (website, country, employees, *rest) in enumerate(a.duplicates, 1):
            out["raw_accounts"].append(dict(
                account_id=f"{a.id}-dup{n}", dataset=dataset, name=a.name.upper(),
                website=website, country=country,
                employees="" if employees is None else employees,
                industry="", remote_policy="unknown", lifecycle=rest[0] if rest else "new"))
        emails = []
        for n, c in enumerate(a.contacts, 1):
            email = email_for(c, a.domain)
            emails.append(email)
            out["raw_contacts"].append(dict(
                contact_id=f"{a.id}-c{n}", dataset=dataset, website=a.domain,
                full_name=c.name, title=c.title, email=email, email_status=c.status))
        for n, (kind, ago, detail) in enumerate(a.signals, 1):
            out["raw_signals"].append(dict(
                signal_id=f"{a.id}-s{n}", dataset=dataset,
                website=f"www.{a.domain}" if n % 2 == 0 else a.domain,
                signal_type=kind, signal_date=day(ago), detail=detail))
        for n, (title, mode, country, posted, closed) in enumerate(a.posts, 1):
            out["raw_job_posts"].append(dict(
                post_id=f"{a.id}-p{n}", dataset=dataset, website=f"https://{a.domain}/careers",
                title=title, work_mode=mode, country=country, posted_on=day(posted),
                closed_on="" if closed is None else day(closed)))
        for n, (ci, ago, channel, outcome) in enumerate(a.touches, 1):
            out["raw_touches"].append(dict(
                touch_id=f"{a.id}-t{n}", dataset=dataset,
                email=(emails[ci] if isinstance(ci, int) else ci).upper(),
                touched_on=day(ago), channel=channel, outcome=outcome))
    return out


def to_csv(columns: list[str], rows: list[dict]) -> str:
    buf = io.StringIO()
    w = csv.DictWriter(buf, fieldnames=columns, lineterminator="\n")
    w.writeheader()
    w.writerows(rows)
    return buf.getvalue()


def build() -> dict[Path, str]:
    files: dict[Path, str] = {}
    merged: dict[str, list[dict]] = {k: [] for k in COLUMNS}
    for dataset, cases in load_sets():
        for k, rows in rows_for(dataset, cases).items():
            merged[k].extend(rows)
        labels = [dict(domain=a.domain, label=a.label, note=a.note) for a in cases]
        files[LABEL_DIR / f"{dataset}.csv"] = to_csv(["domain", "label", "note"], labels)
        counts = {l: sum(a.label == l for a in cases) for l in LABELS}
        print(f"{dataset}: {len(cases)} accounts {counts}")
    for name, rows in merged.items():
        files[SEEDS / f"{name}.csv"] = to_csv(COLUMNS[name], rows)
    return files


def main() -> int:
    files = build()
    if "--check" in sys.argv:
        stale = [p for p, text in files.items()
                 if not p.exists() or p.read_text(encoding="utf-8") != text]
        for p in stale:
            print(f"out of date: {p.relative_to(ROOT)}")
        return 1 if stale else 0
    for p, text in files.items():
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(text, encoding="utf-8")
    return 0


if __name__ == "__main__":
    sys.exit(main())
