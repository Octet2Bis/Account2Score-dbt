# Offline evaluation

All data is fictional. The main set (`fixtures/dev.py`) is the one the models were written with: matching its labels shows the SQL does what [labelling.md](labelling.md) says, not how it does on accounts it has never seen. That is measured on held-out sets, each written and committed before the models were run on it.

## Comparison point

`baseline_list` stands for a CRM view sorted by latest activity: the 15 companies with the most recent signal or open job post, customers and disqualified companies filtered out. It uses the same cleaned domains, so only the decision rules differ. It has no profile gate, no timing rules and no contact check, and it does not try to say "later" or "exclude": only the list is compared.

## Measures

- Status right: the scoring's status (contact this week, later, excluded) equals the label.
- Accounts to contact that reach the list: labelled `contact` and in the list.
- Accounts in the list that belong there: in the list and labelled `contact`.
- Accounts to exclude that reach the list: labelled `exclude` and in the list anyway.

With about 40 accounts per set, one account moves a ratio a lot, so results are given as counts.

## Main set (seen while writing the models)

<!-- results:dev:start -->
Set `dev`: 42 accounts.

| Measure | Scoring | Latest-activity view |
|---|---:|---:|
| Status right (contact / later / exclude) | 42/42 | not attempted |
| Accounts to contact that reach the list | 15/15 | 5/15 |
| Accounts in the list that belong there | 15/15 | 5/15 |
| Accounts to exclude that reach the list | 0 | 7 |

Statuses given by the scoring:

| Label \ status | contact | later | exclude |
|---|---:|---:|---:|
| contact | 15 | 0 | 0 |
| later | 0 | 13 | 0 |
| exclude | 0 | 0 | 14 |

No difference with the labels.
<!-- results:dev:end -->
