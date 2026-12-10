"""Helpers to describe a fictional account in a few lines.

Every company, person and domain here is invented. Domains end in
.example, which is reserved and never resolves.

Dates are written as a number of days before the scoring date
(AS_OF), so that a case reads the same whatever the calendar says.
"""

from __future__ import annotations

import datetime as dt
from dataclasses import dataclass, field

AS_OF = dt.date(2027, 1, 11)  # a Monday; the scoring date of every set

LABELS = ("contact", "later", "exclude")


def day(days_ago: int) -> str:
    return (AS_OF - dt.timedelta(days=days_ago)).isoformat()


@dataclass
class Contact:
    name: str
    title: str
    status: str = "ok"  # ok | bounced | opted_out
    email: str | None = None  # defaults to first.last@domain


@dataclass
class Account:
    id: str
    name: str
    domain: str
    country: str
    employees: int | None
    industry: str
    remote: str  # full_remote | remote_first | hybrid | office | unknown
    label: str
    note: str
    lifecycle: str = "new"  # new | contacted | customer | disqualified
    contacts: list[Contact] = field(default_factory=list)
    # (type, days_ago, detail)
    signals: list[tuple[str, int, str]] = field(default_factory=list)
    # (title, work_mode, country, days_ago_posted, days_ago_closed or None)
    posts: list[tuple[str, str, str, int, int | None]] = field(default_factory=list)
    # (contact_index or a raw email address, days_ago, channel, outcome)
    touches: list[tuple[int | str, int, str, str]] = field(default_factory=list)
    # extra raw rows for the same company, as another tool would export them:
    # (domain as written, country as written, employees or None[, lifecycle])
    duplicates: list[tuple] = field(default_factory=list)

    def __post_init__(self) -> None:
        if self.label not in LABELS:
            raise ValueError(f"{self.id}: unknown label {self.label!r}")
        if not self.contacts:
            self.contacts = [Contact("Alex Martin", "Head of Growth")]


def email_for(contact: Contact, domain: str) -> str:
    if contact.email:
        return contact.email
    first, *rest = contact.name.lower().split()
    last = "-".join(rest) if rest else "contact"
    return f"{first}.{last}@{domain.lower().removeprefix('www.')}"
