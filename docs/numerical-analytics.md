# Numerical analytics

Core has a separate binary numerical domain for estimates. This domain does not
accept or post money. It has no conversion API to `Money` or `ExactDecimal`.
Use exact arithmetic and explicit quantization for financial amounts. See
[the business model boundary](business-models.md).

## Public values

`AnalyticScalar` contains one finite `Double`. It rejects NaN and infinity and
normalizes both zero signs to positive zero. It does not assign a currency or
physical unit to that value.

`NumericalInterval` contains ordered finite endpoints. `midpoint` avoids the
usual overflow from adding two large endpoints. `errorRadius()` returns an
outward location bound about that representable midpoint. It rounds a positive
maximum endpoint distance to its next greater representable value. A singleton
has radius zero. If the outward bound is not finite, the method throws
`unrepresentableBounds`; it does not return an infinite usable error bound.

`NumericalEstimate(value:absoluteError:)` retains a function value, a finite
nonnegative absolute evaluation error, and ordered evaluation bounds. Positive
errors expand the computed lower bound with `nextDown` and the upper bound with
`nextUp`. This prevents a small error from collapsing to a point through binary
rounding. An unrepresentable expanded bound fails. A zero error retains a point
bound. **The caller asserts the error bound.** Core does not derive it from the
function or treat a floating-point zero as proof of an exact real evaluation.
These intervals are not statistical confidence intervals.

`NumericalTolerance(absolute:relative:)` requires finite nonnegative budgets,
with at least one positive budget. Its finite threshold at `x` is
`max(absolute, relative * abs(x))`, calculated in `Double`. An overflowing
relative product fails explicitly. This policy controls location error; it does
not use function residual as a substitute for location error. A relative-only budget
shrinks with the root, so it cannot locate a root at zero: bisection toward zero stays
unconverged until the interval reaches the smallest representable numbers, about 1,000
halvings, and an evaluation with a positive error bound never proves it. `MoneyWeightedPolicy`
therefore requires `absolute > 0` and throws `invalidTolerance` otherwise.

## Bounded root solving

The public boundary is:

```swift
try BracketedRootSolver.solve(
    bracket: interval,
    tolerance: tolerance,
    maximumIterations: 100,
    function: { point in
        try NumericalEstimate(value: evaluate(point), absoluteError: errorBound)
    }
)
```

The solver uses deterministic bisection, method `bisection`, version `1`. The
caller must provide a deterministic function that is continuous on the initial
bracket and correct evaluation errors. The solver retains these conditional
assumptions. It cannot prove them from a closure.

A function bound has positive sign only when its lower endpoint is above zero.
It has negative sign only when its upper endpoint is below zero. The solver
compares these signs without multiplying function values. Opposite verified
endpoint signs establish the conditional starting bracket. An endpoint whose
value and error are both zero can return immediately. A zero nominal value with
positive error cannot take this shortcut.

Each iteration calculates a midpoint and its evaluation. An exact evaluation
can return a singleton bracket. Otherwise, a bracket with an outward radius at
or below the selected threshold can return an estimate. This latter result may
retain an uncertain residual: its location bound comes from the previously
verified bracket. If the bracket is still too wide and the midpoint sign is
uncertain, the solver fails and retains the bracket. It does not choose a sign
from the nominal value.

The iteration limit is `1...4096`, an execution resource limit. Endpoint
evaluations do not count as iterations. At most `maximumIterations + 2` function
calls occur. A newly narrowed bracket needs another midpoint evaluation before
it can become a bracket-tolerance result. If the budget ends first, the solver
reports nonconvergence with that narrowed bracket. An interior point that
cannot be represented causes stagnation unless the existing bracket already
meets the tolerance. Time is O(iterations), excluding the caller's evaluation
cost; retained search state is O(1).

`RootEstimate` retains the value, final bracket, outward location error,
`NumericalEstimate` residual, iteration and evaluation counts, convergence
reason, method/version and conditional assumptions. Its location error and all
stored scalar bounds are finite. No result field asserts a unique root.

## Failures and interpretation

Constructor failures identify nonfinite values, negative or nonfinite errors,
reversed intervals, invalid tolerances and unrepresentable bounds. Solver
failures are typed and retain `RootFailureEvidence` with the final bracket,
counts, last attempted point and available last evaluation:

| Failure | Meaning |
| --- | --- |
| `noSignBracket` | The evaluated endpoint bounds have the same definite sign |
| `uncertainEvaluation` | Evaluation bounds prevent the required sign decision |
| `nonConverged` | The midpoint iteration budget ended |
| `stagnation` | No distinct midpoint can be represented under the selected tolerance |
| `evaluationFailed` | The caller's evaluator threw; failed attempts still count. `RootFailureEvidence.cause` names the thrown `AnalyticError` as `nonfiniteValue`, `unrepresentableBounds` or `invalidErrorBound`, and `other` for any other error |
| `boundsOverflow` | A finite outward location bound cannot be represented |
| `toleranceOverflow` | A finite threshold cannot be represented |

A missing sign bracket does not prove that the function has no root. For
example, a tangent root can have equal endpoint signs. A found root does not
prove that other roots are absent, inside or outside the initial bracket. A
small residual does not establish a small location error without additional
mathematical information. This kernel has no global search, uniqueness proof,
statistical inference, persistence or service integration. Its financial callers
must retain the query, formula and input evidence. See
[the financial runtime inventory](remaining-financial-calculations.md).

## Money-weighted return caller

`PortfolioReturnEngine.moneyWeighted` is a pure financial caller of this kernel.
It requires the common current read, investor-signed dated flows and an explicit
`MoneyWeightedPolicy`. Financial days use ACT/365 Fixed. Contributions are
negative; withdrawals and terminal liquidation are positive. Aggregate exact
flows on each date before sign analysis. With `t_i = elapsed days / 365`, solve:

`NPV(r) = sum(c_i / (1+r)^t_i)`, with `r > -1`.

Normalize by the largest absolute daily amount before binary evaluation. Exact
ratios use half-even scale 15 at the coefficient conversion boundary. This
normalization does not turn money into a numerical scalar that can be posted.
If quantization removes every flow of one sign, such as a flow smaller than
`5e-16` of the largest one that is the only flow of its sign, the outcome is the
numerical failure `coefficientUnderflow`. A dropped flow that leaves both signs
is inside the asserted evaluation error.
The result retains original flows, policy, date basis and calculation context.

The policy requires a positive absolute error for the normalized evaluator. The
caller asserts that the error covers coefficient quantization, binary conversion,
power evaluation and accumulation. Core does not derive a certified libm bound.
Supplying zero error is not allowed at this seam. The bound is conditional
mathematical evidence, not a statistical confidence interval.

Net flows ordered by date with exactly one sign change, such as repeated
contributions followed by withdrawals, have the stated conditional uniqueness
property for `r > -1`: the generalized Descartes rule allows at most one positive
root of the discount factor, and the opposite end signs guarantee one. Flows on
one date are netted first. Patterns with more sign changes return ambiguity and do not select a first root as a unique answer. An absent verified
sign bracket does not prove that no return exists. Numerical failure retains
the root solver's bracket, residual, counts and reason.

At an uncertain interior evaluation, an optional positive lower bound on the
derivative magnitude `|NPV'(r)|` of the normalized evaluator can establish a
location estimate. The sign of `NPV'` depends on the sign of the first flow, so
only the magnitude is bounded. A bound of zero or below is rejected with
`invalidDerivativeBound`:

`radius <= (abs(estimated NPV) + absolute evaluation error) / derivative magnitude lower bound`.

The caller asserts that the derivative magnitude bound holds throughout the verified
bracket. Core intersects this interval with that bracket, rounds endpoints
outward and accepts it only when the location tolerance permits it. The residual
remains tied to the evaluated point. Without that assertion, a small nominal
residual does not establish a small rate error.

The request allows at most 4096 flows and 4096 root iterations. TWR is a separate
ratio calculation over valuations around external flows; it does not use the
binary root solver. Its growth factors are exact, and its running product is
quantized to 20 decimals, half-even, after each period and recorded. Capital growth uses explicit periodic returns and exact
arithmetic with a recorded 20-decimal half-even quantization of the state after
each period. Statistical distribution bands and population resolution bounds are
also separate from numerical evaluation-error intervals.
