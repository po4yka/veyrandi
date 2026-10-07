# Design

## Context

See proposal.md for motivation. All 27 findings in `foundation.json` are confirmed; none is uncertain, so each behavior fix starts from a failing public-boundary test. Pure Core code only: no store, network, UI or concurrency change. All types stay immutable and `Sendable`. Pre-release policy applies: no migration, legacy decoder or compatibility shim; every call site changes in the same commit.

Public test boundaries: `ExactDecimal`, `Money`, `Currency`, `MoneyAllocator`, `CapturedLocalEvent`, `RecordMetadata`, `Space`, `FinancialDate` and `FinancialDateRange` in `VeyrandiCoreTests/Primitives`; `ExactRational`, `DecimalQuantization`, `MoneyCalculations`, `CountUnit`, `QuantityInterval` in `VeyrandiCoreTests/Numerics`. Two internal invariants (limb range, big-integer division) use `@testable import VeyrandiCore`, which `FXConversionTests` already uses.

## Goals / Non-Goals

- Goal: exact or explicit failure for every decimal and rational operation, one pinned currency catalog, and tests for the stated numeric contract.
- Non-goal: a larger decimal type or a product amount ceiling. The 38-digit decimal bound and the 4,096-digit magnitude bound stay.
- Non-goal: change engine behavior outside the owned directories, except the mechanical call-site edits listed in the proposal.

## Decisions

### Decimal arithmetic (F1, F2, F9, F10, F12)

Foundation `Decimal` arithmetic reports loss unreliably: subtraction and multiplication round silently, multiplication wraps an `Int8` exponent, and mantissas at or above 2^128 lose a digit. Alternatives: pre-check statuses and exponent sums (still unsound for rounding), or verify with an inverse operation (unsound because the inverse also rounds). Decision: use `Decimal` only as storage and comparison. Add, subtract and multiply convert both operands to a signed integer coefficient and a scale (new internal `DecimalCoefficient`, built on `SignedMagnitude`), compute with the checked big-integer layer, and build the result through `ExactDecimal(_:)`. That initializer is the single bound: at most 38 significant digits (coefficient with leading and trailing zeros removed) and exponent -128 through 127, with the existing parse round trip kept as a backstop. A result that does not fit throws `precisionLoss` for too many digits or `outOfRange("decimal")` for the exponent. Negation flips the sign directly instead of multiplying by -1. Division keeps `NSDecimalDivide`, but first rejects a zero divisor with `invalidValue("division by zero")`, and keeps the multiply-back check; that check is now sound because multiplication is exact. `hash(into:)` hashes the canonical string, which is normalized (`NSDecimalString` prints 1.00 as "1"). Cost: each operation parses and prints about 40 digits. Accepted: it matches the cost of the existing parse path, and F728 removes the larger overhead.

### Pinned currency catalog (F3, F4, F838)

Decision: new internal `CurrencyCatalog` in Primitives holds a Swift dictionary from code to minor-unit exponent, generated once from the SIX ISO 4217 list one (current) and list three (historical) XML, with the amendment number in a comment. Excluded classes are simply absent, which also removes XFO, XFU, XRE and XEU. `Currency(code:)` derives precision. `Currency(code:minorUnits:)` stays as a validating initializer so a decoded pair is checked, and throws `invalidValue("currency precision")` on mismatch. Alternative: remove the two-argument initializer. Rejected because other areas can add calls that are correct and would then fail to compile after integration. If the XML cannot be fetched during implementation, active codes use the ISO exponent rule (0 for BIF, CLP, DJF, GNF, ISK, JPY, KMF, KRW, PYG, RWF, UGX, UYI, VND, VUV, XAF, XOF, XPF; 3 for BHD, IQD, JOD, KWD, LYD, OMR, TND; otherwise 2) and historical codes use a one-time snapshot of the OS list; the comment must say so. ICU display digits are not used for active codes because they differ from ISO for codes such as HUF and COP. Call sites: the eight FX validation calls become `Currency(code:)`; the three tests that used USD or EUR with 3 digits use KWD or another real 3-digit code. F838 second half (recording rejected feed codes as unmapped) is not done here: it belongs to the Integrations area, and the docs say metals and funds are meant to be dropped. The test pins accepted and excluded classes instead of reading the OS list.

### Exact allocation (F13, F654)

Decision: rewrite the allocator on `UnsignedMagnitude`. Convert weights to integers at a common scale with `DecimalCoefficient`, compute `floor(units * weight / total)` and the integer remainder per share, order by remainder descending, then by recipient ID bytes. The UUID byte order equals the old uppercase-hex string order, so results stay stable; the sort key is computed once per share. `AllocationRemainder.swift` is removed. The 38-digit weight limit disappears; a share still fails with `precisionLoss` if it cannot become a decimal. F654: do not wire the allocator into other flows in this change (no current request needs it). Document in `docs/domain-model.md` that the allocator is the rule for proportional shares of one accepted whole, and that scheduled-slot suggestions in `docs/financial-engines.md` deliberately distribute residual units across the remaining slots.

### Rational and big-integer layer (F728, F39, F38, F31, F34)

F728: replace the per-limb 30-step search with Knuth Algorithm D adapted to base 1,000,000,000 (normalize by a small multiplier, estimate each quotient limb from the top limbs, correct at most twice). Replace `decimalString.count` in `init(checked:)`, `multiplied` and `scaledByPowerOfTen` with an O(1) digit count from the limb count and the top limb. Division scratch values stay unchecked, as the docs already allow for trial products.
F39: `scaledByPowerOfTen` builds limbs directly (shift by whole limbs, then one small multiplication), so `init(decimalDigits:)` has no caller and is deleted. F38: `init(checked:)` throws `invalidValue("magnitude limb")` when a limb is not below the base; test through `@testable`.
F31: the checked limit applies to accepted magnitudes, so quantization must not materialize `n * 10^scale`. Decision: divide the integer part, then continue long division past the radix point in chunks of at most nine digits, with the remainder times 10^chunk as unchecked scratch (one extra limb, the same allowance as trial products). The final remainder drives rounding exactly as before. The verifier's fix (divide the integer part first, then scale the remainder) is not enough because the remainder can be as long as the denominator. The doc gains the statement that only accepted magnitudes are bounded.
F34: add `assert(!denominator.isZero)` in the internal initializers (cheap, debug only) and a seeded randomized test that compares canonical output with an independent reduction on small operands. A debug gcd assertion is not added because it would double the cost of every operation in the debug test build. The public contract is already stated in the docs; the new tests are the evidence.
F26: delete `NumericResultPolicy` and its two doc sentences.
F40: delete the `policy` parameter from `MoneyCalculations.converted`. The spec already requires half-even at destination precision; explicit boundaries use `quantize(convert(...))`. The existing override test changes to that form.
F41: `QuantityInterval.quantizedOutward(scale:)` throws `outOfRange("interval scale")` for a money unit when scale exceeds the currency minor units. Conservative option: fail closed. Coarser scales stay valid because outward bounds remain correct. Other units keep 0 through 127.

### Display text (F21, F36)

Decision: one internal helper in Primitives, `DomainText.label(_:maximumLength:)`, trims whitespace and newlines, rejects an empty result, any scalar with general category control or format, and a length above the bound. Space name bound is 100 characters; count-unit identifier bound is 256 because purchasing-power units embed a free-form purpose string. A longer purpose now throws instead of producing a unit; no current purpose is near the bound. `Space` stores the trimmed name.

### Dates and metadata (F697, F8, F682)

F697: when an instant is present, compare its local date (and, if present, hour, minute and second; sub-second ignored) in the stated zone with the captured values using a Gregorian calendar fixed to that zone, and throw `invalidValue("captured event time")` on mismatch. Conservative: fail closed. A local time that falls in a DST gap with no instant is not rejected, because the docs store local entry as typed and no rule says otherwise.
F8: add `LifecycleState.recoveryWindow` (30 days) and use it from `TrashGroup`; the ledger file `CommandRecoveryModels.swift` changes two lines. The proposed `updatedAt >= removedAt` rule is not adopted: no doc states it, and about twenty fixtures in other areas build a trashed state with the default `updatedAt`. The existing rule `removedAt >= createdAt` stays.
F682: no code change in the owned area. The `Date()` default in `DateRoles` and `RecordMetadata` is the entry-time capture the domain docs require, and about 165 call sites rely on it. Add one sentence to `docs/domain-model.md`: engines and application code pass an explicit instant; the default is for entry capture only. The `CardFundingEngine` metadata default is in the Planning area and is reported to the orchestrator, not changed here.

### Test-gap groups (F742, F29, F661, F24)

Add parameterized and seeded tests at the public boundaries above. Independent references: precomputed vectors from Python `fractions` and `decimal` (the generator command is kept in a test comment), and Fibonacci numbers (computed by addition only) for greatest-common-divisor checks: gcd(F(9000), F(6000)) = F(3000). Seeded tests use a SplitMix64 helper in the test target. Timing is guarded with the Swift Testing `.timeLimit(.minutes(1))` trait on the 2,000-digit case; no wall-clock assertion. F742 engine horizon tests (10-year monthly payoff, 1-year daily deposit, 360-period annuity) belong to the Capital area; here the 2,000-digit rational tests cover the digit-growth risk, and the Capital engines are reported to the orchestrator.

## Risks / Trade-offs

- Wrong catalog exponent for a historical code. Mitigation: pin test samples for active and historical classes and record the source in the file comment.
- Algorithm D off-by-one. Mitigation: seeded identity tests (`q*b + r == a`, `r < b`) at 1 to 2,000 digits, limb-boundary vectors around 10^9 and 10^18, and the Fibonacci gcd reference.
- Cross-area compile or fixture failures from the currency and `converted` changes. Mitigation: grep every call site before the change, run the full `swift test`, and list the touched files in the handoff.
- Slower decimal arithmetic. Mitigation: compare full `swift test` time before and after; Algorithm D and O(1) digit counts offset the added parsing.

## Migration Plan

None. The app is unpublished; schemas and call sites change directly.
