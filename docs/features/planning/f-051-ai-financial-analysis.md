# F-051 — AI financial analysis and chart explanations

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Provide derived explanations of a selected financial view without allowing generated text to change the ledger or perform financial actions.

## Scope

- Explain a chart or answer a question about selected periods and records.
- Show the input period, filters, source totals, assumptions, and incomplete coverage.
- Keep the explanation beside its evidence and support questions in plain language.
- Allow cancellation and removal of results; require explicit consent for external processing.
- Reuse F-160–F-167 for cross-domain scope, conversation, evidence, and run controls. Provider eligibility and adapters are separate in the [AI plan](../../ai/README.md).

## Acceptance

- An explanation can be traced to displayed inputs and does not alter records, prices, budgets, or payments.
- Unsupported claims, unavailable processing, timeout, or insufficient evidence produce an honest unavailable result and retain the original report.

## Dependencies and decisions

Needs reports and an AI service boundary. Decide local versus remote support, eligible devices and languages, payload minimization, retention, quotas, citation structure, and validation of generated numerical claims.
