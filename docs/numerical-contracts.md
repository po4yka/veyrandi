# Numerical contracts

The Core calculation layer keeps accepted financial input exact. AI provider
prices and charges are billing facts of the person's provider account, not
ledger amounts: they use Foundation `Decimal` read from exact decimal text, with
one explicit rounding, and never `Double` (`NativeAIPricing`). `ExactDecimal`
remains the finite decimal boundary for stored amounts, rates and entry values.
Its arithmetic does not round a repeating quotient. `ExactRational` retains such
quotients until a caller selects a result policy. These types are immutable,
`Hashable` and `Sendable`. They do not read stores, accept ledger commands or
change balances.

A decimal has at most 38 significant digits and a power-of-ten exponent from
-128 through 127; a larger input or result fails and is never rounded. Equal
decimals hash alike by their canonical string, so values that differ in any
digit do not share a hash through a floating-point conversion.

See [calculation execution](calculation-foundation.md) for resolved inputs, traces
and snapshots, and [bounded analytics](numerical-analytics.md) for approximate
values, error bounds and root searches.

## Exact representation and arithmetic

`ExactRational(ExactDecimal)` is a total conversion of an already validated finite
decimal. `ExactRational(numerator:denominator:)` accepts finite decimal operands
and rejects a zero denominator. Every result has a reduced signed integer
numerator and a positive integer denominator. Zero is `0/1`; a negative
denominator moves its sign to the numerator. Equivalent fractions have the same
hash and equality value. The canonical numerator and denominator strings expose
the exact basis without a binary floating point conversion.

`adding`, `subtracting`, `multiplied(by:)`, `divided(by:)`, `negated` and
`compared(to:)` preserve this basis. Comparison returns `ComparisonResult` and is
throwing, so a resource failure remains explicit. Division by zero returns
`DomainValidationError.invalidValue("division by zero")`. Construction with a
zero denominator returns `invalidValue("zero rational denominator")`.

The implementation uses unsigned base-1,000,000,000 integer limbs and a separate
sign. Addition uses the denominator GCD before scaling, then cancels the sum
against the common factor. Multiplication and division cancel opposite factors
before multiplication. Comparison uses successive integer quotients and
remainders instead of a potentially oversized cross product. Integer division
uses Knuth Algorithm D in base 1,000,000,000. No new package
dependency or `Double` financial intermediate is used.

Each accepted integer magnitude and checked arithmetic intermediate has at most
4,096 decimal digits. Growth beyond this limit returns
`DomainValidationError.outOfRange("rational representation")`. Division scratch
values (normalized operands and trial products) can use one extra limb; they do
not become accepted magnitudes. This is a computation resource limit, not an application
amount ceiling. A reducible operation can still fail if its checked intermediate
exceeds the limit. A limb at or above the base returns
`invalidValue("magnitude limb")`. Inputs remain unchanged on failure. The finite
decimal result
boundary can be smaller and independently reject a result.

For limb lengths `n` and `m`, addition and subtraction use `O(max(n,m))` work;
schoolbook multiplication uses `O(n*m)` work. Algorithm D estimates each
quotient limb from the top two limbs and corrects it at most twice, so division
uses `O((n-m+1)*m)` work. Digit counts come from the limb count and the top limb
in `O(1)`. GCD and comparison repeat exact division. The fixed representation
limit bounds memory;
it does not promise constant running time for all supported inputs.

## One explicit quantization boundary

`DecimalQuantization(scale:rounding:)` accepts scale 0 through 127. Its default
mode is `.halfEven`. Other modes are `.floor`, `.ceiling`, `.towardZero` and
`.awayFromZero`. Invalid scales return `outOfRange("decimal scale")`.

For `x = sign * n/d`, quantization obtains the exact integer quotient and
remainder of `n * 10^scale / d` by long division: it divides `n` by `d`, then
continues past the radix point in chunks of at most nine digits. The product
`n * 10^scale` is never built, so only accepted magnitudes are bounded by the
4,096-digit limit; each chunk step uses one extra scratch limb. Half-even
increments when the remainder exceeds
its complement, or when both are equal and the quotient is odd. Directed modes
use the sign and a nonzero remainder. The result is assembled as decimal digits
and validated by `ExactDecimal`. There is one rounding step. If that finite
output cannot be represented exactly, the decimal boundary throws its precision
or range failure instead of rounding again.

`QuantizedDecimal` retains `value`, original rational `basis`, selected `policy`
and `wasRounded`. `wasRounded` means a nonzero remainder was discarded. It does
not mean that the displayed decimal has trailing zeroes. Callers cannot use a
public initializer to fabricate this evidence.

| Exact basis | Policy | Result |
| --- | --- | --- |
| `10/3` | scale 2, half-even | `3.33` |
| `1/8` | scale 2, half-even | `0.12` |
| `3/8` | scale 2, half-even | `0.38` |
| `-1/8` | scale 2, half-even | `-0.12` |
| `-1/8` | scale 2, floor | `-0.13` |
| `1/8` | scale 2, ceiling | `0.13` |
| `5/2` | scale 0, half-even | `2` |

For a near tie, let `e = 1 / (3 * 10^40)`. At scale 2, `1.005 - e` becomes
`1.00`, and `1.005 + e` becomes `1.01`. Rounding an intermediate approximation
to `1.005` would lose this distinction. The rational basis retains it.

## Units, ratios and intervals

`NumericUnit` distinguishes a scalar, money with a `Currency`, duration with a
`DurationUnit`, count with a `CountUnit.identifier`, and asset with a
`ScopedReference<AssetUnit>`. `AssetUnit` is a numeric identity tag, so
`Numerics` does not depend on the capital `Asset` type; it uses the raw ID of the
asset. A count identifier is trimmed, has 1 through 256
characters, and has no control or format character; a failure returns
`invalidValue("count unit")`. Unit identity includes the currency metadata and the
asset scope. Two equal asset IDs in different spaces are different units. These
references identify quantities; they do not grant read or write authority.

`ExactQuantity(value:unit:)` retains a rational and its unit. Addition and
subtraction require equal units. Currency conflicts return `currencyMismatch`;
other unit conflicts return `invalidValue("numeric unit mismatch")`. `scaled`
uses an explicit scalar and retains the unit. Durations do not have implicit
conversions. In particular, month and year do not imply a fixed number of days
or seconds. Calendar rules belong to a separate date calculation.

`ratio(to:)` returns `ExactRatio` with a rational value, numerator unit and
denominator unit. `applying(to:)` requires the quantity unit to match that
denominator, cancels it and returns the numerator unit. For example, 4 hours
divided by EUR 20 is `1/5 hours/EUR`. Applying that ratio to EUR 20 returns
4 hours. Applying it to USD 20 fails. No fuzzy or implicit unit conversion occurs.

`RationalInterval(lower:upper:)` requires ordered exact bounds. `QuantityInterval`
also requires matching units. Equal bounds are permitted. `quantizedOutward`
rounds the lower bound with floor and the upper bound with ceiling. For a money
unit the scale must not exceed the currency `minorUnits`; a larger scale returns
`outOfRange("interval scale")`. A smaller scale stays valid because the outward
bounds still contain the exact interval.
`QuantizedInterval` and `QuantizedQuantityInterval` retain the original basis
and both quantization records. Thus `[1/3, 2/3]` at scale 2 becomes `[0.33, 0.67]`,
and `[-2/3, -1/3]` becomes `[-0.67, -0.33]`. These intervals express mathematical
bounds; they do not assert statistical confidence or complete source coverage.

## Money and foreign exchange bridge

`MoneyCalculations.quantity` converts `Money` to an exact money quantity.
`quotient(_:by:)` returns an exact money quantity, including a repeating result.
`convert(_:using:)` requires the source currency in `ExchangeRateBasis` to match
the money currency and returns an exact target money quantity. The bridge does
not select or fetch a market rate.

`quantize(_:using:)` accepts only a money quantity and returns `QuantizedMoney`
with the finite money and its quantization evidence. `converted(_:using:)`
combines exact conversion with one final quantization. Its policy is always
half-even at the target currency's `minorUnits`. The result retains the accepted
exchange rate as well as the exact rational basis. An explicit boundary uses
`quantize(convert(...), using:)`; accepting the output as a ledger entry still
requires the entry precision rule.

For EUR 1 divided by 3, retain the exact `1/3 EUR` quantity. Apply a declared
`3 USD/EUR` ratio and obtain exactly USD 1 before target rounding. Rounding the
EUR quantity first would produce a different result. Calculation nodes retain
the exact operands and disclose any explicit intermediate quantization.

An entry that accepts a saved inverse or cross rate quantizes that rate to 12
decimal places, because it has no exact decimal. The record retains the quantized
rate as its accepted rate, and the movement uses that rate.

A cross-currency transfer with a sent and a received amount and no typed rate
derives its accepted rate from them: the exact ratio of received to sent, quantized
half even at the smallest scale from 12 to 30 decimal places at which the conversion
of the sent amount gives the received amount. The record keeps both amounts as typed
and refuses the entry when no such scale exists. A typed rate is used as typed. A
rate that comes from an earlier record is dropped when one of the amounts changes.

A refundable deposit keeps the rate that it accepted when it left cash, either
direct or as the exact inverse of the stored rate (`1/2` for EUR to USD 2), so
neither the deposit nor a settlement quantizes a new rate. The exact converted
shares of the active returns of one deposit are summed and quantized once at the
cash minor unit, half even. A return moves that total less the cash of the other
active returns (`DepositReturnCash.next`), so USD 100 at 0.915 paid EUR 91.50 and
USD 33.33, 33.33 and 33.34 return EUR 30.50, 30.49 and 30.51. Core checks this when
a command changes the money of a return, and also that the return states the rate
of its deposit. A trashed return takes its rounding with it, so a read checks only
that active settlements stay inside the deposit amount and cash. A restored return
moves the same difference from the exact total, so a restore can change its cash by
a minor unit. A new or edited return whose total adds no cash is refused, because a
return movement is nonzero; a retention can close that remainder.

## Verification boundary

Public tests cover fraction equality, signed identities, zero division,
cross-cancellation, the 4,096-digit boundary, comparison without cross products,
signed ties and directed modes, recurring near ties, decimal output failures,
unit mismatches and outward intervals. Numeric red/green evidence is in the
test results of the change in Git history. These checks prove pure Core behavior. Persistence,
provider-rate correctness, database coverage and UI disclosure require their
own validation. Stored schema compatibility is not part of this unreleased app.

## Checks

[Rules and their checks](rules.md) maps the rules of this document to these checks:
[`decimal-to-double`](rules.md#source-rules), [`money-double`](rules.md#source-rules), [`core-sendable`](rules.md#source-rules), [`quantized-public-init`](rules.md#source-rules).
