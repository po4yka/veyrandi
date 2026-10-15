## Context

Root inspected actual installed screenshot B3E72955 after the native draft-read journey. The warning and Retry appeared below the compact sheet fold after disabled Manual and Repeat recent.

## Goals / Non-Goals

Make the existing recovery controls visible on initial chooser presentation. Preserve the readable space context and all existing entry/recovery semantics. Do not enlarge the sheet or change copy.

## Decisions

Place the draft recovery section immediately after space context, before unavailable entry choices. Assert the complete warning and Retry frames are inside the actual chooser viewport intersected with the app window, with Retry hittable, before any scroll.

## Risks / Trade-offs

Viewport assertions require the installed native hierarchy. The worker cannot infer native acceptance from portable source checks.

## Validation

The existing unreadable-drafts native fixture gains exact warning and Retry visibility assertions. Root runs the unchanged financial expectations and inspects the actual compact sheet. Source-only section ordering does not earn native acceptance.
