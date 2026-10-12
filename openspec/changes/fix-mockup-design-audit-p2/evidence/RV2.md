# RV2 — List pages: no stale Back target, focus return, one column on iPad (review of R10a)

Review findings: (high) only `page-close` cleared `UI.listReturn`, so after a reset, a
review scenario, or a tab change, Back from a later detail page landed on an old list page;
(high) section pages on a regular iPad took the dashboard columns (`data-cols=3`, two empty
columns); (medium) Back to a list page left focus on the body; (low) the `.grp` line kept a
stale comment.

Fix: the action wrapper sets `UI.listReturn` on every page change, to the list page only
when that list page opened the new page, else null. `resetTransient`,
`selectReviewScenario`, and `navigateDestination` clear it. After Back, focus moves to the
row that opened the closed page. `ipdCap` caps list pages at 720 pt like a record page, so
they take one column. The comment moved to the rule it describes.

TDD: `DetailPagesPushTests.test_the_list_return_never_goes_stale` and
`test_list_pages_take_one_column_on_ipad`. Red: `afterReset` and `afterScenario` were
`'sub-list'`, focus was `page-close`, and the iPad section page had `cols '3'`. Green:
null, null, focus on the `subscription:` row, and `cols '1'`.
