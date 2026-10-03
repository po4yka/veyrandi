# J-072 — Compare negative net wealth

Status: Planned.

## Goal and linked features

Include liabilities and incomplete assets before comparing net wealth. Uses F-043, F-140, F-142, and F-150–F-153.

## Preconditions

The synthetic household has known assets of 240,000 and debts of 260,000. One asset field is initially unknown. The selected comparison requires equal allocation between two eligible adults. A compatible synthetic country distribution has thresholds of negative 15,000 at percentile 10 and negative 5,000 at percentile 20.

## Main path

1. Open Net wealth comparison. Review asset classes, debt, ownership, valuations, and the reference date.
2. Request a rank while the asset field is unknown. Inspect the incomplete-input state and missing-field explanation.
3. Confirm that the missing item is explicitly zero after review. Inspect net household wealth of negative 20,000 and the documented negative 10,000 per-adult value.
4. Select the compatible country distribution. Inspect the percentile 10–20 band and its negative thresholds.
5. Request the global view. Inspect its separate coverage and monetary basis before accepting a supported result or its unavailable state.

## Result

Debt is included and negative wealth is preserved. The country result has a bounded rank. Income, account balance, and missing assets do not replace net wealth.

## Recovery and alternatives

An unknown liability, stale valuation, unsupported asset definition, or incompatible global basis stops the affected comparison. The user can correct inputs or keep only the valid country result.

## Selected defaults and activation gates

Use reviewed owned assets minus liabilities, including negative values, explicit ownership shares and dated valuations. Pension inclusion follows the source metric. Show missing coverage and imputed global estimates; incompatible valuations cannot produce an exact rank.

Follow [F-142](../../features/insights/f-142-net-wealth-distribution-position.md) and the
[product baseline](../../product-decisions.md). Synthetic values do not establish
real population coverage or production provider approval.
