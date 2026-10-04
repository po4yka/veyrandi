# Design

## Context

See proposal.md. The audit covers the financial implementation after 0fc780f through 3f69424, plus the domain design in 0fc780f. Independent typography, visual design and skill updates are outside the financial scope.

## Goals / Non-Goals

Use public Core APIs to reproduce each confirmed failure. Preserve exact arithmetic, immutable value reads and explicit missing coverage. This audit does not activate planned storage, cloud, UI or service routes.

## Decisions

- Separate native global claim validation from as-of effect selection. Future accepted claims still reserve their actual capacity, but cannot make a current result paid.
- Use accepted event conversion to verify settlement claims. Market conversion serves reporting only.
- Keep payoff interest exact between economic boundaries. Quantize only an explicit posted or presented payment.
- Validate every supplied record's space before lifecycle/date selection. Removed rules cannot win resolution.
- Preserve historical account type and unit ownership. Check pre-command history as well as working activity before an ownership edit.
- Workers own distinct domain files. The parent owns specifications, combined review, final gates and Git publication.

## Risks / Trade-offs

- Synthetic values do not prove durable storage or financial UI execution. Record this limit in evidence.
- A candidate finding may be expected behavior. Require a controlling contract and runtime regression before changing behavior.
- New findings can require added scenarios. Validate the extended delta before each dependent fix.
