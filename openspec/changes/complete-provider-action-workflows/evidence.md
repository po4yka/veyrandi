# Evidence

Scope: current-book HTML session routes. No native UI or actual provider execution, card/mandate issuance, evidence delivery or refund was performed.

## Observed public-boundary cycles

`mise exec -- python3 -m unittest discover -s tools/tests -p 'test_provider_action_workflows.py'`.

- Confirmation red: no provider route; green: separate execution grant, explicit terms confirmation and no actual until receipt evidence review.
- Recovery red: absent original-identity lookup; green: unknown-confirmed resolves its receipt, proved-not-sent retry keeps one request, changed grant/storage failure/mismatched receipt changes no money.
- Entity lifecycle red: absent mandate/card/dispute commands; green: mandate pause and card freeze retain Active until confirmation; local reminder is separate; partial refund linked once with EUR 25.00 of EUR 100.00.
- Reconciliation green: existing EUR 100.00 expense match keeps one actual; insufficient-funds mandate retry retains one occurrence and one reviewed charge; shared Reader/book change rejects submission.
- Card review red: selected virtual type/use absent from confirmation; green: Single-use virtual card and One-off purchase are explicit.

Latest focused suite: 12 passed. Proved source-reference acceptance linked the existing 42.80 payment with one actual and unchanged 957.20 balance. Native production TDD does not apply because no Swift behavior changed. Relevant prior suites: connection 20, Settings 92 and handler hygiene 10 passed. Strict OpenSpec and git diff --check passed. Final `build-gate -- mise exec -- ./tools/check.sh` passed (exit 0): 2103 Python tests in 132 batches, zero failed workers/import errors; 2150 Swift package tests; production coverage 93.13% against 93.08% floor. Workflow, secret, specification, project/skill and lint checks passed. Two later provider terms/feed regressions also passed in the final 12-test provider suite; the final AI 13-test suite passed after the policy pace adjustment.

## Browser review

Loopback 8766, normal EN/light payment confirmation and larger RU/dark 400-point Split View unknown receipt, financial review and card restriction confirmation. No horizontal overflow in inspected states. Unknown receiver result had no ledger actual; lookup made the separate financial review available. Fixed ledger heading to name ledger confirmation, shortened its title and disabled title hyphenation. Card review names selected type/use after regression correction. Existing component/color/amount roles retained; no new artwork/motion. Outputs in `.local-output/provider-browser/`.

Mobbin unavailable after tool removal; 60fps unavailable. No reference-product layout or real provider capability claim. Native four-layer acceptance, VoiceOver, keyboard, live eligibility/quote/recipient verification, auth/handoff/receipt lookup, mandate/card scope enforcement, external evidence/retention, feed linkage and durable replay remain unrun. Review selectors and receiver references are synthetic evidence only.
