# Swift boundaries

Use this reference when advice depends on Swift semantics or build settings.

## Establish the actual configuration

Inspect the selected compiler and SDK, language mode, deployment target, default
actor isolation, strict concurrency, and upcoming-feature settings. Use
`project.yml`, `Package.swift`, and effective target settings; a compiler version
alone does not determine a module's behavior. Check current official documentation
or a focused compiler reproduction when a required API fact remains uncertain.
Use availability guards for APIs newer than the deployment floor. An API already
covered by that floor needs no branch for an unsupported older system. Keep
guards for the supported range separate from stored-data compatibility policy.

Caller-actor behavior of nonisolated async functions depends on the relevant
feature flag or explicit isolation annotation. Distinguish nonisolated execution,
actor isolation, and transfer across an isolation boundary. Approachable
Concurrency is a configuration choice, not an automatic correction. Preserve the
project settings unless the authorized change includes changing them.

This project uses Swift 6 language mode with `NonisolatedNonsendingByDefault` on
and `nonisolated` default actor isolation. A nonisolated async function runs on
the caller's actor; mark work that must leave that actor with `@concurrent`.
`ExistentialAny` requires `any P`, and `MemberImportVisibility` requires an import
for each module whose members a file uses. Read the full list of upcoming features
in `Package.swift` and `project.yml`.

For isolation, Sendable, actor reentrancy, and callback bridges, use
[swift-concurrency](../../swift-concurrency/SKILL.md). For view state and UI work,
use [swiftui-expert-skill](../../swiftui-expert-skill/SKILL.md). Keep those skills as
the detailed implementation guides rather than copying their procedures here.

## Choose semantics, then verify

- Structured children have a scoped lifetime. Unstructured tasks need an explicit
  owner and cancellation policy. Cancellation is cooperative; check it at useful
  boundaries and preserve the operation's truthful final state. Recheck mutable
  assumptions after suspension. Task ordering does not make actor work a transaction.
- Use nonthrowing discarding task groups for nonthrowing children. Use the throwing
  variant when child failures must propagate; verify its cancellation and cleanup
  behavior. Do not ascribe throwing behavior to the nonthrowing API.
- `fileprivate` gives file scope. `private` gives declaration scope with the
  language's same-type extension rules. Choose the smallest scope needed by callers.
- Measure a relevant workload before adding concurrency or low-level storage
  changes for speed. Record the observed bottleneck and result; syntax alone does
  not prove a performance benefit. Use [ios-performance](../../ios-performance/SKILL.md)
  to select the measurement.

Use [swift-testing-expert](../../swift-testing-expert/SKILL.md) for test design and
`docs/testing.md` for repository layers. Keep strict checks, warnings, and required
test lanes intact. Fix the cause of a diagnostic rather than weakening a gate.
Apply the pre-release data policy in `AGENTS.md` to schema or storage changes.

## Diagnostics

Financial amounts, balances, derived numbers, and identifiers can be sensitive
even when their type is numeric. Keep them out of diagnostics and test artifacts;
default log formatting is not a privacy policy. Use synthetic data and review any
necessary diagnostic field with [ios-privacy](../../ios-privacy/SKILL.md). Report
the effective settings, observed check, and remaining uncertainty in the handoff.
