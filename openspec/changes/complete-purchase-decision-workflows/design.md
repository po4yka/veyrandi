# Context

Owners: DESIGN.md; docs/purchase-decisions/{README,screen,calculation-rules}.md; F-260–F-269; docs/{product-decisions,domain-model,data-model}.md. Preserve the approved visual system and existing native-style forms, lists, sheets, and menus. No extra tab.

# Decisions

Use one current-book session store for check settings, rules, challenges, reviews, and system drafts. A check is transient. Wait and decision metadata live on the existing purchase plan. Links use the existing plan-to-actual boundary. Reviews retain actual identity and derive deletion/refund behavior from the ledger. Never copy an actual into a new ledger. Use exact minor units and BigInt division at rounding boundaries. Preserve nominal local wait time through DST; use elapsed 48 hours for pending commitment changes.

Every write reviews a source snapshot, checks current-book access, and uses the existing failure injector. Failure and stale source preserve entered values and saved state. Duplicate confirmation has one effect. Goal funding opens the existing contribution review; draft or estimate alone cannot change progress. System surfaces are offline handoff simulations; actual platform delivery stays unverified.

# Public test boundaries

HTML labels, generated content, fields, and dispatched actions through tools/tests/mockup_runtime.cjs. Tests set only synthetic clocks and data as review fixtures; actions and financial effects are exercised through real handlers. Cover exact examples and negative paths. Native TDD does not apply: no Swift production behavior changes. Template regressions follow observed red/green per vertical slice.

# Validation

Focused test_purchase_decision_workflows.py, affected root/index suites, strict OpenSpec, build-gated tools/check.sh, and browser renders at normal EN and larger RU with hidden amounts. Record each observed result in evidence.md. Browser evidence cannot accept native VoiceOver, notifications, Shortcuts, Wallet, or financial engine integration.
