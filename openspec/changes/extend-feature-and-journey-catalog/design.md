# Design

## Context

See `proposal.md` for the documentation gap. The existing catalog uses stable
feature IDs and four sections per description. User journeys need a second ID
space so they can reuse several features without duplicating their contracts.
Source reports and media must remain ignored and absent from public documents.

## Goals / Non-Goals

**Goals:** Map each newly identified function to one owner; connect features into
observable paths; preserve numeric, privacy, and recovery boundaries.

**Non-Goals:** Implement financial services, select providers or release scope,
add platform targets, or change canonical specifications or application behavior.

## Decisions

- Add F-090 and later IDs; preserve existing IDs. Extend an existing description
  for a detail in its scope instead of creating a second feature for that detail.
- Use J-001 and later IDs for journeys. Each contains a goal and linked features,
  preconditions, a main path, result, recovery, and unresolved implementation
  decisions. Synthetic examples are acceptance designs, not runtime evidence.
- Keep direct bank reading separate from payment authority, local recurrence
  separate from external autopayment, and payment blocking separate from service
  cancellation. Provider actions remain conditional future scope.
- Keep the feature registry as the scope index and add a journey registry for
  navigation. A gap-review document distinguishes additions from clarified scope.
  Source mappings and citations remain in ignored local output.
- Use structural and link validation for documents, strict OpenSpec validation,
  and the repository gate. Production TDD is not applicable because no behavior
  changes. No actor, state ownership, or concurrency implementation changes.

## Risks / Trade-offs

- Source descriptions can be old or contradictory → use primary sources for
  important gaps, record conflicts locally, and omit unsupported guarantees.
- Complete documents can be mistaken for implemented features → mark each entry
  Planned and retain separate implementation decisions and acceptance evidence.
- Provider actions can imply execution authority → state eligibility and separate
  confirmation requirements in each affected feature and journey.
- Many paths can repeat scope → reuse feature IDs and keep a concise recovery
  section; do not copy a full feature description into every path.

## Open Questions

Release subset, providers, roles, calculations, service terms, and security
contracts remain decisions for later implementation changes. They do not block
this documentation-only catalog extension.
