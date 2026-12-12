## Context

The chooser already owns its detents, pending work and navigation. Each capture source can have a separate availability state.

## Goals / Non-Goals

Show the difference between the two manual starts. Keep the capture consent and review flows intact.

## Decisions

Use two cards and a compact group of sources. A carousel would hide methods and require discovery of a second scroll direction. Reflow pairs into one column when text needs space. Retain the native list for vertical scrolling and keep the destination separate from method labels. Use the existing surfaces and press feedback.

## Risks / Trade-offs

A long status or space name can increase height. Allow wrapping and vertical scrolling. Test both languages and large text. Keep explicit button identities so that a tap reaches only its own route.
