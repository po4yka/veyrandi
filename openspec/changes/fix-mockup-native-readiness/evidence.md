# Evidence

Per-fix red/green records are in `evidence/f01.md` through `evidence/f11.md`. All checks use synthetic offline artifacts. Native Swift was not changed. Native TDD, Simulator rendering, VoiceOver, device lock privacy, signing, provider calls, and persistence acceptance are outside this implementation.

## Browser review

Rendered the integrated artifacts in Chrome through Playwright on 2026-10-12. Inspected the resulting screenshots in `.local-output/mockup-readiness/` (ignored local review evidence).

| Area | Observed result |
| --- | --- |
| Overview tiles | iPad 13 landscape, L English/light and xxL Russian/dark: figures, category legends, and goal/tile content fit their cards. Nine geometry combinations passed in the regression. |
| Navigation | Actual sidebar clicks return to the selected Supermarket record on iPad. Phone tabs at xxL preserve the record and Back control. Account/record independence, deleted selections, and space reset are covered by runtime regressions. |
| Opening balances | L/xxL opening editor renders the revised effective date and balance preview without overlap. Runtime tests verify same-day effects and unavailable pre-anchor history. |
| Funding | A KWD account without a rate produces Incomplete, preserves the input, and blocks Save funding in L/xxL. Disabling all backing after assigning EUR 1600 shows EUR 1600 Shortage while preserving the stored assignment. |
| Refundable deposits | Actual controls recorded EUR 300 paid, EUR 200 returned, and EUR 100 retained. Exposure closed to zero; consumed spending was EUR 100. English L and Russian xxL sheets rendered without clipping. Independent review found edit/restore coverage defects; three added regressions now reject incompatible or under-covered settlements. |
| Cumulative refunds | The second EUR 12.99 refund shows cumulative excess; the warning and Save action fit at L/xxL. |
| AI evidence | Editing Video streaming to EUR 112.99 leaves the completed total EUR 1378.22 and evidence EUR 12.99, with a stale banner and Ask again. The Russian xxL hidden view masks financial details. |
| Live Activity | Generic and hidden projections use Trip instead of the private name across banner and all Island regions. L and xxL output inspected. |
| Subscription candidates | Root review at L/xxL shows matching, different-amount, multiple, and missing candidates without claiming payment. |
| Calendar comparison | All twelve future months and the matching historical window are named. Missing history and partial September are explicit; no percentage comparison is fabricated. L/light and xxL/dark inspected. |
| Calendar captions | Renewal-grid and comparison captions have an 8-pixel gap from their preceding content, with zero horizontal overflow. All three captions pass L/xxL and light/dark geometry cases. |

Browser inspection proves these HTML states only. It does not accept the proposed Live Activity as product scope or replace native checks.

## Integrated checks

- OpenSpec strict change validation passed.
- `mise exec -- ./tools/check-specs.sh`: 51 current items and 46 archived changes passed.
- Integrated targeted checks: 54 iPad tests, 27 calendar tests, 6 subscription-candidate tests, 42 financial/funding tests, and 2 added backing tests passed.
- Final integrated financial module: 20 tests passed, including 9 deposit tests and the three independent-review regressions.
- `build-gate -- mise exec -- ./tools/check.sh`: passed after integration on 2026-10-12. All 1,755 Python tests passed in 110 workers with no import errors. Workflow/security checks, project and skill checks, Swift lint, package compilation and package tests passed. Production line coverage was 93.13% (21,178/22,740), above the 93.08% floor.
- The earlier 1,752-test run found the obsolete deposit copy assertion and the Russian punctuation issue; both were corrected before the successful clean rerun.
- `git diff --check`: passed. No Swift, Xcode graph, or package manifest changed. Native Simulator, VoiceOver, device, and provider acceptance were not run.

Independent follow-up review on `a4b447a1` reproduced the original deposit edit and restore cases. Both are now rejected without changing accepted data. A valid remaining GEL 100 return credits EUR 35 and closes original, account, and reporting exposure to zero. No further actionable issue was found in that focused review.

## Closed as superseded (2026-11-02)

- Owner decision 2026-11-02: close this change and archive it with `--skip-specs`.
- Superseded by `fix-confirmed-mockup-defects`, which modifies the same two development-workflow requirements and is archived with them.
- Task 12.3: commit `890d6497` and its fix commits are ancestors of `origin/main` (`git merge-base --is-ancestor 890d6497 origin/main` exits 0). No hosted check result is claimed here.
- Its own scenarios for those two requirements do not reach the canonical spec.
