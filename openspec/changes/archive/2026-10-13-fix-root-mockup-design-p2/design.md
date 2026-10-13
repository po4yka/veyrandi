# Design

Use the existing self-contained HTML, action router, integer-cent ledger, and
privacy boundary. Workers use separate scratch copies; the parent integrates
one finding at a time. New selectors live in the review panel. Native iPad,
VoiceOver, layout, and touch acceptance require separate execution.

## Scenarios

1. Capital shows 30 Jun, 31 Jul, 31 Aug, and 24 Sep as synthetic snapshot dates.
   The current point is labelled as of 24 Sep; ranges contain only covered data.
2. Every expense category has an exact amount, share, and source route. Hidden
   mode exposes no amount, proportion, or data-dependent chart shape.
3. A compact iPhone container and large text use wrapping titles, growing
   controls, and a plain-text chip fallback when the capsule does not fit.
4. Russian roots, task surfaces, dates, money, and accessible text use Russian
   locale rules. User-entered names retain their identity.
5. Transactions starts with search, filter scope, and a compact summary.
   Analytics explains a comparison supported by the actual September ledger.
6. Review fixtures distinguish valid zero from unavailable values and incomplete
   totals. Reset restores normal inputs. Fixtures do not save or alter the ledger.

## Validation

Observe failing boundary tests before implementation and passing tests after it.
Use the Node VM harness for generated markup and routed actions. It has no layout
engine and cannot prove computed styles, clipping, focus, or touch behavior.
Use strict OpenSpec validation and the repository gate. Record actual outcomes.
