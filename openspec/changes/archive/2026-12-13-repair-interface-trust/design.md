## Context
Separate screens read the same state but apply different rules to it.
## Goals / Non-Goals
Keep the book and financial calculations unchanged. Use the existing design system.
## Decisions
Use local field state for new input to keep saved data out of accessibility values. Compare the draft with its initial state before closing. Use explicit navigation and date coverage instead of an extra gesture or a success flag inferred from an empty queue. Keep source dates and gaps when displaying history.
## Risks / Trade-offs
Shorter reports can lose context. Keep amounts, dates, estimate markers, accessible labels and links to source data. Check the smallest and largest states.
