# Design

## Context

See proposal.md. Existing worktrees and unpublished work belong to the owner.
Images already exist as separate files; embedded copies can be replaced by hash identity.

## Decisions

Use extension attributes for graphics, including SVG, and a directory rule for artwork
ZIPs. Keep JSON, HTML, Python, Markdown and other source text in Git. Use relative URLs
so hydrated galleries remain usable offline. Preserve ZIP bytes, including old embedded
galleries inside historical bundles. The authoritative inventory is the Git index.

Pin Git LFS 3.8.0 as a development tool. Bootstrap it before Apple checkout using the
existing pinned mise action in the runner temporary directory, then use checkout's
LFS option with credentials persistence disabled. Source-only security/review jobs do
not need raster payloads. Existing history secret scanning remains enabled.

Test at git check-attr, staged pointer, gallery output, local clone/hydration and
validator CLI boundaries. Stage changed media before validation so the expected SHA
and size are explicit. Validate gallery references and visually inspect representative
pages. No Simulator run is needed because asset bytes and app source remain unchanged.

## Risks / Trade-offs

- LFS transfer can fail on quota or authentication: fail closed and document recovery.
- Current conversion retains old large Git blobs: provide a separate full-history plan.
- Rewriting refs invalidates commit IDs and signatures: preserve original refs and
  dirty worktrees in verified backups, and publish only inventoried remote heads.
- LFS needs extra downloads: state current unique bytes and avoid unnecessary CI downloads.
- Local integration cannot prove GitHub object availability: report hosted validation separately.

## Transfer

Renormalize only managed paths in an isolated worktree. Verify SHA-256 identity against
HEAD and preserve existing hooks when installing repository-local LFS support.

The owner authorized publishing to main and then rewriting history on 2026-10-17.
Perform the rewrite in an independent clone. Preserve each branch's source behavior;
add hydration support and text galleries to maintained heads. Use an explicit old/new
ref map and atomic force-with-lease updates. Do not change billing or branch protection.
Keep existing dirty worktrees intact and provide the commit map for recovery.

The Node 24.13.1 failure reproduces in the existing hash-markup security test and
matches nodejs/node#62393. Pin Node 24.22.0, whose release includes V8 backport
0b94a9fd23ba. Retain test assertions, runtime optimization, and process deadlines.
This dependency change needs no new app TDD; repeat the existing failing public
test and run the whole gate. Process-test failures require separate diagnosis.
