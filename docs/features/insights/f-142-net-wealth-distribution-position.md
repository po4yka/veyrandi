# F-142 — Net wealth distribution position

Status: Rules only.

## Purpose

Compare reviewed net wealth with a supported country or global wealth distribution. Keep this stock measure separate from income over a period.

## Scope

- Review financial and nonfinancial assets, liabilities, valuation date, ownership, and missing items.
- Apply the selected distribution's asset coverage and individual or household allocation rules.
- Preserve zero and negative net wealth; distinguish missing assets or debts from explicit zero values.
- Show a supported percentile interval, top or bottom band, and any lower-wealth statement with its named population.
- Explain country versus global coverage, market-rate versus purchasing-power basis, source age, and modelled estimates.

## Acceptance

- Assets of 240,000 and debts of 260,000 produce negative 20,000 before any documented allocation.
- An incomplete asset list or a household value compared with an adult distribution blocks the rank until resolved.
- A balance-only proxy, unsupported global series, or invalid conversion cannot produce a lower-wealth population claim.

## Dependencies, defaults and gates

Use reviewed owned assets minus liabilities, including negative values, explicit ownership shares and dated valuations. Pension inclusion follows the source metric. Show missing coverage and imputed global estimates; incompatible valuations cannot produce an exact rank.

Use the [fact family](../../insights/README.md),
[product baseline](../../product-decisions.md), and
[domain calculation rules](../../domain-model.md).
