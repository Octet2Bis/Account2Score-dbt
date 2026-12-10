# How accounts are labelled

Every fictional account carries one label, written by hand from this page and not from the SQL. The labels say what an operator would decide on the scoring date, Monday 11 January 2027, when preparing the week's outreach.

| Label | Meaning |
|---|---|
| `contact` | Write to this company this week. |
| `later` | The company fits, but not this week: no reason to write now, contacted too recently, a conversation is already going, nobody to write to, or the company is on hold. |
| `exclude` | The company is out of the target, or asked not to be contacted. |

## Target (default configuration)

- Company based in Europe (EU, EEA, United Kingdom, Switzerland).
- Between 10 and 1,000 employees. A company whose size is unknown stays in.
- Industry: B2B software, fintech, marketplace, e-commerce, health tech, ed tech.
- Works remotely (fully remote or remote first), or has an open remote role in Europe in a go-to-market function.
- Not already a customer, not disqualified.

## Exclude

- Out of the target above.
- Every contact at the company asked to be removed.
- The company said no in the last 6 months.

## Contact this week

All of these:

- In the target.
- A recent reason to write, roughly in the last four weeks: funding, a new head of growth, marketing, sales or revenue, a change of CRM or automation tool, or an open role in a go-to-market function (growth, revenue operations, sales or marketing operations, CRM, lifecycle, marketing automation) posted in the last two months and still open. Older events fade; two reasons are stronger than one.
- Someone to write to: a reachable person (email not bounced, not opted out) who leads a go-to-market function or the company.
- Not contacted in the last 14 days, and no conversation going (no positive reply in the last 30 days).
- No layoffs and no acquisition in the last three months.

At most 15 accounts a week. If more deserve it, the strongest reasons go first.

## Later

Everything in the target that is not "contact this week".

## Data quirks every set contains

- The same company exported several times by different tools (`www.`, upper case, a scheme, a country written as a name).
- Missing size or work mode.
- Touches logged by email address in upper case.
- Signals written with or without `www.`.
