# Design

## Decisions

Keep one shared skill tree and the existing Claude symlink. Copy the three
relevant Ponytail skills unchanged from upstream commit
`09c434ab73ca43761c5d8b0c5d341926c2fba710`, with MIT notices and lock provenance.
The shared guide routes coding tasks to the core skill. Review and audit skills
remain on demand. Plugin lifecycle hooks and the optional usage board are not
needed; they add state outside this checkout.

Count active change directories without reading tasks at startup. Detailed
progress remains available through the pinned OpenSpec wrapper. Keep environment
warnings and archive exclusion. Retain all stop-hook safety checks; classify
paths once and avoid added-line scans where no marker patterns apply.

The local check table separates agent-only edits from shared tooling/build edits.
A prompt or hook edit has no app compilation or artwork-render boundary; those
checks remain in normal CI. Shared validation script changes still select the
repository gate. This avoids a new command, check mode, or custom runner.

Use command-boundary hook tests for red/green and existing skill integrity checks
for discovery and content loading. Documentation and vendored prompts do not
change app behavior, so production Swift TDD does not apply. Preserve existing
Swift coverage and CI gates; no app build or Simulator run is needed.

## Risks

Client discovery refresh may need a new session. Static path checks prove shared
files are readable, not that each installed client activated a skill. Report
client loading checks separately. Sampled session counts establish prompt size,
not cost or latency. Do not archive other changes based on checked tasks.
