---
name: fitness-functions
description: Write architecture fitness functions — deterministic tests that enforce a project's hard rules (module boundaries, offline guarantees, content contracts) from inside its own test target. Use when a constraint lives only in prose (AGENTS.md, module contracts, OpenSpec specs, code review) and should become un-arguable.
last_verified: 2026-07-24
review_by: 2027-07-01
---

# Architecture Fitness Functions

**Veyrandi project note:** Swift code has no comments ([ADR 0001](../../../docs/adr/0001-no-code-comments.md)), tests included. Put the cited contract and the reason for a deliberate update into the test name and the failure message, and remove every comment when you copy a template.

A fitness function is an ordinary test that enforces an architectural rule instead of a behavior. It lives in an existing test target, runs when that target is selected, and turns "the agent said it's fine" into an exit code. This is the gauntlet's answer for invariants no unit test of behavior can see: a file quietly importing a framework it must not touch, a registry drifting from its documented size, user-facing copy breaking its format contract.

## When This Skill Activates

Use this skill when:
- A project hard rule exists only in prose — `AGENTS.md` rules, `docs/architecture/module-contracts.md`, OpenSpec specs, file-header comments, review checklists ("the ledger never sends a network request", "only the sync layer may import CloudKit")
- A code review keeps re-checking the same structural rule by hand
- A structural review finding is being graduated into permanent enforcement
- A count, boundary, or content format was broken silently once already

## Why a Test, Not a Lint Rule

A per-line regex (SwiftLint `custom_rules`) can flag a *line*. A fitness function can assert a *set*: "the files importing MusicKit are exactly these four", "the mode registry has exactly 21 entries", "every case's copy fits the format". Sets, counts, and cross-file facts need code, and putting that code in the test target means no new tooling, no CI wiring — it rides the `test` gate that already exists.

## The Three Patterns

### Pattern 1: Import-Boundary Allowlist Scan

Enforces "only these files may import X." The test walks the shipped source tree and compares the *actual* importer set against an allowlist — so a fifth importer fails a test, not a code review.

Key rules (learned in production):
- **Resolve the source root from `#filePath`**, never a hardcoded path — the test stays correct wherever the repo is checked out. For a `Sources/<Module>` layout, the repository root is three levels above `Tests/<Module>Tests/File.swift`.
- **Match anchored import lines**, not `contains` — comments documenting the contract itself must not count as hits. Accept an optional attribute and access modifier and an optional kind keyword (`@preconcurrency import X`, `public import X`, `internal import X`, `@testable import X`, `import struct X.Y`). Reject `import XY`.
- **Compare paths relative to the source root**, not `lastPathComponent`.
- **Compare full sets, not counts** — the failure message then names the drifted file.
- **Exclude non-shipping directories deliberately** (DEBUG-only spikes, generated code) and say why in a comment: the guarantee is about what ships.
- **The allowlist is a fence, not a headcount.** Widening it is a legitimate, *documented* decision: when a new file genuinely belongs inside the boundary, the test failing is the system working — record why in the allowlist comment, then add it.
- **Cover an actual bypass route** when existing checks do not already protect it. An import-only check misses a file calling the underlying API directly (every file already imports Foundation, which is enough to reach `URLSession` without importing the fenced framework). Scan for the raw API strings (`URLSession(`, `URLSession.shared`) outside the boundary too.

Template: `templates/ImportBoundaryTests.swift`

### Pattern 2: Runtime Sentinel

Enforces "this code path never *attempts* X" — stronger than "happens to succeed without X." The canonical case is an offline guarantee: use a `URLProtocol` subclass that intercepts, counts, and fails the requests of the session under test, drive the real production path, and assert the counter stayed at zero.

Key rules:
- Inject the sentinel through `protocolClasses` of the `URLSessionConfiguration` that the session under test uses. `URLProtocol.registerClass` covers `URLSession.shared` only; a session made with a `.default` or `.ephemeral` configuration is not intercepted. The template does both. A session that the path makes from its own configuration is not counted; find those with a Pattern 1 scan for `URLSession(`. The sentinel does not cover `NWConnection` or background sessions.
- The counter is static and Swift Testing runs tests in parallel. Mark the sentinel suite `.serialized` and guard the counter with a `Mutex` (URL loading calls `canInit` from its own threads).
- The sentinel **fails** requests loudly (never lets them reach the network) — a regression fails in CI instead of silently succeeding against a live server.
- Assert `interceptedRequestCount == 0`: the contract is *zero attempts*, not zero successes.
- Drive the real path (real service, real composition), with only storage in-memory.

Template: `templates/NetworkSentinelTests.swift`

### Pattern 3: Contract Pins

Pins facts that must change *deliberately*, never by drift.

**Count pins** — registry and configuration sizes:

```swift
@Test func rootDestinationsMatchTheNavigationContract() {
    #expect(RootDestination.allCases.count == 5,
            "DESIGN.md section 1 names five root destinations; change this count only together with that decision")
}
```

Pin counts only when the exact count is a contract. Cite that contract and the reason for a deliberate update; avoid a history ledger in code.

**Copy-contract pins** — structural rules on user-facing content, iterated over `CaseIterable` so new cases are covered automatically:

```swift
@Test func everyRootDestinationHasATitleAndASymbol() {
    for destination in RootDestination.allCases {
        #expect(!destination.titleKey.isEmpty, "\(destination.rawValue) has no title key")
        #expect(!destination.symbolName.isEmpty, "\(destination.rawValue) has no symbol")
    }
}
```

Plus a few **verbatim exemplars** pinned with exact equality — a future content pass must change those deliberately, not by accident.

Template: `templates/ContractPinTests.swift`

## Process

### Phase 1: Identify the Invariant

Name the violated or unprotected contract in `AGENTS.md`, module contracts, or OpenSpec. Check existing behavior tests and tooling under [test value](../../../docs/testing.md#test-value) before adding a detector. A prose rule alone does not require another test.

### Phase 2: Pick the Pattern

| The rule is about… | Pattern |
|---|---|
| Which files may use a framework/API | 1 — import-boundary scan (+ API-surface companion) |
| What a code path may *do* at runtime | 2 — runtime sentinel |
| A size, format, or exact content | 3 — contract pins |

### Phase 3: Write the Suite

Reuse or extend the relevant suite when coverage is missing. The matching template can help; name the test after the guarantee (`OfflineGuaranteeTests`), not the mechanism. Every failure message must tell the fixer **which side to change** — the code or the contract — and where the contract is documented.

### Phase 4: Verify Detection

Use existing detector tests or recorded failures to verify that a real violation
fails with a useful diagnostic. If that evidence is missing, use an isolated
violation fixture or a reversible deliberate-break drill, then verify the valid
case. Do not alter unrelated work or repeat a demonstrated failure for a ritual.
Select the affected checks through [local acceptance](../../../docs/testing.md#select-local-checks)
and record actual results and any gap in the change's evidence.

### Phase 5: Ship in the Test Target

Keep the suite in the relevant existing test target. Select local execution by risk; normal CI retains its full gate. Commit only when the user requests it.

## Output Format

```markdown
## Fitness Function: [invariant]

- **Rule source**: AGENTS.md rule / module contract / OpenSpec requirement / [file header]
- **Pattern**: import-boundary | runtime sentinel | contract pin
- **Suite**: Tests/[Name]Tests.swift
- **Detection evidence**: [existing detector test, observed failure, or selected drill] and actual result
```

## Common Pitfalls

| Pitfall | Problem | Solution |
|---------|---------|----------|
| `contains("import X")` matching | Comments about the rule count as violations | Compare exact trimmed lines |
| Hardcoded source paths | Breaks on other checkouts/CI | Derive root from `#filePath` |
| Pinning incidental counts | Refactors cause irrelevant failures | Pin only a documented contract and cite its reason |
| Import check only | Direct API calls bypass the fence | Cover relevant bypass routes when not already checked |
| No detection evidence | Scan bug silently passes everything | Reuse detector tests or verify a representative violation |
| Allowlist grows without comment | Fence decays into a headcount | Each entry documents why it's inside the boundary |

## References

- `docs/development-workflow.md` — implementation and evidence rules
- `docs/code-quality.md` — the lint and size budgets
- `tools/verify-coverage.py` — the package coverage floor
