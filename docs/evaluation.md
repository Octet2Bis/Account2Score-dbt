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

## Held-out set 1, models of ab5704e

`fixtures/holdout.py`, 40 accounts, committed in `eba005f` before the models were run on it. The results below come from that first run: no rule and no label changed between the commit and the run.

The same person wrote the models and the labels, so both follow the same reading of [labelling.md](labelling.md). The set holds situations the main set does not: countries, titles and work modes written in other ways, an opt-out logged only as a touch, a touch from a shared address, an event dated after the scoring date, and reasons close to the four-week edge.

<!-- results:holdout:start -->
Set `holdout`: 40 accounts.

| Measure | Scoring | Latest-activity view |
|---|---:|---:|
| Status right (contact / later / exclude) | 33/40 | not attempted |
| Accounts to contact that reach the list | 9/14 | 5/14 |
| Accounts in the list that belong there | 9/10 | 5/15 |
| Accounts to exclude that reach the list | 1 | 7 |

Statuses given by the scoring:

| Label \ status | contact | later | exclude |
|---|---:|---:|---:|
| contact | 9 | 1 | 4 |
| later | 0 | 12 | 1 |
| exclude | 1 | 0 | 12 |

Differences:

| Account | Label | Scoring | Reason given | Label note |
|---|---|---|---|---|
| `bexleyledger.example` | contact | exclude | outside Europe | German company with the country written in German; funding 8 days ago. |
| `bramleyops.example` | later | exclude | not remote | Work mode unknown and its only open role is on site. |
| `callowaylearn.example` | contact | exclude | outside Europe | British company written UK; new CMO 10 days ago. |
| `delby.example` | exclude | contact | funding 6 days ago | The only contact asked to be removed; logged as a touch, address still marked ok. |
| `dovetailforms.example` | contact | later | no reachable decision maker | The decision maker's title is in French; funding 12 days ago. |
| `eastbrookcart.example` | contact | exclude | not remote | Hybrid, but an open RevOps role written 'Remote (EU)' posted 7 days ago. |
| `fallowsystems.example` | contact | exclude | industry out of profile | Industry written 'software' (B2B software); new VP Sales 9 days ago. |
<!-- results:holdout:end -->

What the differences show:

- Reference data: a country written in its own language (`Deutschland`) or as `UK` is not in the country reference, so two companies in the target were excluded as outside Europe.
- Wording: a title in French (`Directrice Marketing`), a work mode with a region (`Remote (EU)`) and the industry written `software` were not read.
- Opt-out: a request to be removed logged only as a touch, with the address still marked ok, did not stop the account from reaching the list. This is the most serious difference: the list should never hold someone who asked to be left alone.
- `bramleyops.example` was labelled `later`, but [labelling.md](labelling.md) puts a company with an unknown work mode and only an on-site role out of the target. The label looks wrong; it is left as it was frozen.

### After the fixes (set 1 is now seen)

The differences above were then fixed: a table of other ways to write a country, French titles, work modes with extra words, industry aliases, and opt-outs or bounces logged as touches now make the contact unreachable. A data test now checks that nobody who opted out is the person to write to.

Run again on set 1 after the fixes: status right 39/40, accounts to contact that reach the list 14/14, accounts in the list that belong there 14/14, accounts to exclude that reach the list 0. The remaining difference is `bramleyops.example`, whose label is the one in question above. These figures no longer measure anything new: the fixes were written with set 1 in view. The next measure needs a new held-out set.
