## Context

The lab chip had a focus spot, a stronger light below the bead. The production chip of `replace-sentence-chip-with-light-bead` does not draw it. The token source and the token gate (`tools/color_tokens.py`) have the trail and the flat fill only.

## Goals / Non-Goals

**Goals:**

- The requirement names only the values that the token source stores.

**Non-Goals:**

- A change of a token value, of the gate, or of the chip.

## Decisions

- Remove the focus spot from the requirement, and add no value to the token source. The requirement must follow the built chip; a stored value that no code reads would be a second error.

## Risks / Trade-offs

- None. The gate checks the same two values before and after this change.
