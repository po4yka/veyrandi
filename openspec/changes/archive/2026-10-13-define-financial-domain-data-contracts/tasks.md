# Tasks

## 1. Decision and domain documentation

- [x] 1.1 Record explicit answers and delegated defaults in `docs/product-decisions.md`; verify coverage of questionnaire areas 1-108 and separate runtime gates.
- [x] 1.2 Define canonical business terms and deterministic rules in `docs/domain-model.md`; verify money, date, anchor, refund, funding, and trash examples independently.
- [x] 1.3 Define the logical entities, keys, relations, commit rules, and recovery state in `docs/data-model.md`; verify multicurrency ownership and no duplicated financial effects.

## 2. Product and integration consistency

- [x] 2.1 Reconcile product/design/architecture, affected feature descriptions, and journeys; verify 190 unique features and 141 unique journeys with unchanged planned status.
- [x] 2.2 Define mandatory client-protected sync and key recovery in `docs/architecture/security-and-recovery.md`; verify authoritative sources and separate credentials from encryption keys.
- [x] 2.3 Reconcile backend-free connectors, automation, AI, and both payer routes; verify explicit feasibility gates and unchanged incomplete connector tasks.
- [x] 2.4 Add conditional navigation pointers to project guidance and OpenSpec context; verify preserved pre-release warnings and local documentation links.

## 3. Integration validation and publication readiness

- [x] 3.1 Review the combined documentation diff and catalog/links; verify owner policy, selected defaults, and unimplemented behavior are distinct, and record TDD as not applicable.
- [x] 3.2 Run strict OpenSpec validation and `./tools/check.sh` for the intended documentation candidate; record commands, outcomes, and any blocked checks in `evidence.md`.
- [x] 3.3 Run structured review, inspect intended staged content, and verify preservation of unrelated work; record the observed result.
- [x] 3.4 Confirm the authorized `main` publication target, documentation-only candidate, and preserved unrelated work before commit.

After these documentation tasks pass, commit and push under the owner's explicit authorization. Report the observed remote/local identity in the handoff;
publication is not a documentation behavior task.
