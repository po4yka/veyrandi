# J-080 — Source contract through fact eligibility

Status: Planned.

## Goal and linked features

Admit only a defined and permitted statistical basis into a personal fact. Linked features: [F-140](../../features/insights/f-140-comparison-profile-and-basis.md), [F-148](../../features/insights/f-148-personal-fact-feed.md), [F-150](../../features/insights/f-150-statistical-source-contracts.md), [F-152](../../features/insights/f-152-statistical-comparability.md).

## Preconditions

A synthetic candidate series describes national household consumption for a past year. A user requests an income comparison. No production source is enabled by this scenario.

## Main path

1. Review the candidate's official definition, access channel, redistribution terms, attribution, reference period, and available cohort.
2. Record its exact metric contract and allowed use. Keep unreviewed neighboring series outside the approved catalog.
3. Check the requested fact against the contract. Identify that household consumption is not the selected income basis.
4. Offer the supported consumption context with an accurate label, or leave the income comparison unavailable. Show the source explanation before any changed profile is accepted.

## Result

The catalog has one explicit scope of approval. An institution's general reputation cannot approve every dataset. The user sees a supported context or an explained absence, with financial records unchanged.

## Recovery and alternatives

Unclear rights, missing units, unavailable cohorts, and removed access block the affected calculation. Manual profile entry does not repair an incompatible statistical source. An alternative requires its own reviewed contract.

## Selected defaults and activation gates

Repository review approves each exact series, terms, eligible markets, precedence, transformations and revision triggers. Coverage must be verified per target country; EU is not one homogeneous statistical system. Candidate research does not enable production access. No private data is sent to a statistical query.

Follow [F-150](../../features/insights/f-150-statistical-source-contracts.md) and the
[product baseline](../../product-decisions.md). Synthetic values do not establish
real population coverage or production provider approval.
