# Design

## Context

See proposal.md. Core already owns exact Decimal money, date-only values, scoped
identity and domain records. ExactDecimal division rejects repeating quotients.
Snapshot records currently accept caller-provided results. The current test
graph uses Swift Testing and generated Xcode source entries.

## Goals / Non-Goals

Goals: executable pure numerical and resolved-input boundaries, retained exact
bases, deterministic trace and explicit partial/unavailable results. These are
shared prerequisites for every planned calculator.

Non-goals: actual reports, recurrence, debt/return product workflows, persistence,
network, UI, new targets, dependencies, crypto or migrations. Scalar root solving
is numerical infrastructure; it does not implement investment return reporting.

## Decisions

### Exact rational representation and quantization

Use reduced signed integer numerator and positive denominator. Internal unsigned
base-ten limbs support divmod, GCD and cross-cancellation without binary money
conversion. Bound internal magnitudes to 4096 decimal digits and fail explicitly;
this is a computational representation limit, not a product amount ceiling.
All existing finite Decimal inputs fit the boundary. Public exact arithmetic
remains unchanged. DecimalQuantization carries scale 0...127 and half-even,
toward-zero, away-from-zero, floor or ceiling. Final integer quotient/remainder
selects the output once, then ExactDecimal validates representability.

ExactRational, ExactQuantity, ExactRatio and ordered intervals are public test
boundaries. Scalar, money, duration, named count and scoped asset units do not
convert implicitly. Interval rounding is outward; it is not a confidence interval.
Money conversion and quotient bridges retain exact rational and rounding evidence.

### Analytic contract

Keep finite AnalyticScalar and NumericalEstimate separate from money. Evaluation
uncertainty is supplied explicitly by the trusted mathematical evaluator; it is
not inferred from a floating-point zero. A deterministic bisection solver accepts
a sign-changing bracket, explicit tolerances and bounded iterations. It records
method/version, evaluations, final bracket and residual. Caller continuity and
sign/error assertions remain explicit assumptions. Uncertain signs, arithmetic
stagnation and nonconvergence fail with evidence. No global uniqueness assertion
or implicit conversion to exact money is provided. Bisection gives a small,
auditable bounded method; interpolation acceleration is not required for this
correctness boundary.

### Consistent inputs and execution

CalculationReadBasis identifies space, principal, store UUID, store generation
and access revision. A trusted future adapter supplies resolved immutable record
metadata, typed named values, date roles, dependencies, provenance and disclosed
scope. CalculationBasis validates common identity/generation, unique fields and
references, query selection/dependency resolution, financial lifecycle and
explicit selected date eligibility. Forecast mode requires forecast/scenario kind and an
explicit period; both selected and financial dates stay inside that horizon. Dependence on unavailable dates/rates stays
visible; dependency vintages are not silently rewritten to the cutoff.

Typed program operations cover same-unit sums/differences, exact scalar products
and quotients, quantity scaling/ratios, money conversion and explicit rounding.
Stable topological order validates cycles, unreachable steps and resource limits before execution.
Programs have fixed ceilings of 1024 steps and 16384 operands; caller limits may only be lower.
Missing operands propagate unavailable by default. Only an explicit partial sum
may omit them, retaining identified gaps. Quantization occurs at named output
boundaries and each trace retains the exact basis and selected policy.

CalculationEvaluation creates CalculationSnapshot from execution, with no public
independent result initializer. Preserve read-only consumer properties and update
all current fixture call sites directly. New rational/typed result variants retain
values rather than casting recurring fractions into Decimal. Keep scopes and
document disclosure compatible with existing ContextManifest validation.

Freshness compares store/access identity and generation as well as used revisions.
Conservative generation invalidation detects new query members. This slice needs
no selective cache/index implementation. Captured snapshots remain immutable.
No Core token grants access or proves a consistent database read; adapter trust
and durable isolation are named explicitly.

## Public TDD boundaries and ownership

- Numeric worker: new Domain/Numerics and Numerics tests; numeric-evidence.md.
- Calculation worker: Domain/Calculation, Life/CalculationSnapshots and Calculation
  tests; calculation-evidence.md.
- Analytic worker: Domain/Analytics and Analytics tests; analytics-evidence.md.
- Parent: money bridges, existing snapshot consumer fixtures, integration vectors,
  tracked implementation documentation, generated project, final gates and Git.

Workers share the checkout and preserve all other changes. Use isolated ignored
SwiftPM scratch paths when needed; symlink real sources/tests, never copy an
implementation. Observe assertion failures on compiling public boundaries before
the corresponding minimal fix. Compiler failures are not red evidence.

## Risks / Trade-offs

- Integer arithmetic defects -> independent decimal/rational vectors, signed
  divmod tests, cross-cancellation, near ties and property checks.
- Resource growth -> bounded magnitudes, program/evaluation limits and typed
  failures; no truncated or partially accepted monetary output.
- Trusted input metadata -> document adapter responsibility; reject inconsistent
  read bases, reference scope and stale generations at execution.
- Uncertain roots -> retain conditional numerical evidence; reject uncertain
  signs and do not claim uniqueness or investment-return completion.
- Direct snapshot API change -> update current fixtures; preserve no unreleased
  data format and add no legacy path.
