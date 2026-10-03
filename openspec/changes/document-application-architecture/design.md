# Design

## Context

See [proposal](proposal.md) for scope. The repository has Core/UI shell modules,
a large planned catalog, and separate planning families. Parallel code-quality,
typography, and validation work is outside this change.

## Goals / Non-Goals

**Goals:** Keep one architecture entry point and focused linked documents. Explain
shared financial rules, command ownership, dependency direction, recovery, and
future acceptance without restating every feature.

**Non-Goals:** Implement modules, schemas, UI, connectors, AI, sync, cloud access,
new dependencies, or changes to canonical behavior specifications.

## Decisions

- Update the existing architecture entry point instead of creating a second
  competing overview. Preserve observed setup constraints and mark target design.
- Use eight topic documents instead of one long file. Each owns one concern;
  domain-family notes remain the source for detailed feature contracts.
- Keep a five-module target graph with App composition. Create targets only as
  selected vertical slices need them; avoid a package or protocol per entity.
- Use common commands/queries and distinct ledger/evidence/obligation/plan/result
  meanings. They explain duplicate prevention across all input routes.
- Record SwiftData as a gated local candidate. Do not treat framework names as
  proof of rollback, sync uniqueness, cross-process isolation, or shared roles.
- Keep external models read-only and facts deterministic. Proposed changes use
  user review, revalidation, and the ordinary application commit path.
- Preserve conflicting iPad release timing as a decision gate. No platform scope
  is changed by this documentation task.
- Use `skip_specs: true`: no executable or spec-level behavior changes. Production
  TDD is not applicable. Document and repository checks provide current evidence;
  public command/query, persistence, adapter, and UI tests belong to future slices.

## Risks / Trade-offs

- Readers may confuse planning with implementation → label status and observed
  code, put future acceptance checks next to contracts, and retain provider gates.
- Topic documents may drift → keep one document map, resolve links, review shared
  entity/module names, and link existing family contracts instead of copying them.
- Concurrent work may enter publication → stage one owned document at a time,
  verify each commit path and metadata, and leave unrelated index/worktree intact.
- Framework or provider facts may change → retain primary references and require
  live contract/runtime checks before the affected implementation slice.

## Publication

Publish each architecture document and each OpenSpec Markdown artifact in a
separate Conventional Commit on `main`. Include scaffold metadata with proposal.
Inspect all intended diffs and validation first, then push the completed sequence.
Verify remote/local SHA agreement. No schema deployment or migration applies.

## Open Questions

Future implementation selects storage behavior, transport/roles, model routes,
statistical coverage, and release timing at the gates in the
[delivery plan](../../../docs/architecture/delivery-plan.md). These questions do
not block documenting the proposed architecture; they block only their own slices.
