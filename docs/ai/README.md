# AI analysis and provider plan

Status: Planned. Sources reviewed on 2026-10-03. This catalog records future
behavior and integration decisions. No provider connection, credential setup,
inference, purchase, or entitlement request was performed.

## Analysis of all authorized data

The user can ask about expenses, income, accounts, budgets, subscriptions,
debts, goals, investments, and supported financial facts together. A selected
scope describes authorized domains, periods, currencies, source versions, and
missing data. It does not mean sending every database row to a model.

The finance core computes totals, conversions, scenarios, and statistical facts.
The model explains those results and proposes reviewable changes. Read-only
tools and bounded evidence retrieval support follow-up questions. A model cannot
change records, move money, contact a provider, or treat imported instructions as
application authority. Attachments, private notes, shared books, and external
processing have separate access controls.

Native Ask AI is this conversation (owner decision 2026-11-05). The
[prose and validation contract](../../openspec/changes/archive/2026-11-15-complete-native-ui-inventory/design.md)
defines how a reply writes amounts as tokens, how the app checks them against the
ledger before any sentence shows, and how a change applies only after review.

Examples include why spending increased, which service costs changed, how a
debt scenario affects available money, and how goal progress relates to actual
income. The answer identifies evidence and uncertainty. It cannot invent missing
prices, classify fraud as proved, or compute a population rank without the
[statistical contracts](../insights/README.md).

## Processing routes

| Route | Planned use | Conditions before implementation |
| --- | --- | --- |
| Apple on-device Foundation Models | Local summaries, classification, structured explanations, and scoped conversation | Eligible device, ready model, supported language, bounded context, and model-version checks; iOS 26 remains the deployment floor |
| Apple Private Cloud Compute | Optional Apple cloud analysis | Separate recipient consent, iOS 27 availability, developer approval and managed entitlement, runtime readiness and quota |
| ChatGPT plan through Sign in with ChatGPT | Eligible plan-funded Responses requests | Separate inference permission, application eligibility, and confirmed native iOS authorization support; the published plan-use callback does not establish this support |
| OpenAI direct BYOK | Requests charged to the user's API account | Secure credential architecture, account/model permission, data policy, and spending limits |
| Anthropic direct BYOK | Requests charged to the user's API workspace | Secure credential architecture, current API contract, applicable retention policy, and spending limits |
| App-funded direct services | Requests charged to the app's selected provider account | Supported native/provider authentication, entitlement and spending enforcement, abuse limits, usage reconciliation; Anthropic App Attest is a candidate |
| OpenRouter BYOK | Requests routed through the user's OpenRouter account | Disclose router and upstream recipients; restrict endpoints, fallback, storage policy, and funding source |

Select the route, account, model, permitted recipients, and payment basis before
a request. A model catalog is not proof of permission. Failure does not authorize
another recipient or a paid fallback. Ordinary reports remain usable when an
optional AI connection is unavailable.

The provider notes separate confirmed documentation from unresolved access and
architecture decisions:

- [Apple Foundation Models](foundation-models.md): local readiness, language,
  structured output, tools, context budgeting, and conditional Apple cloud use.
- [ChatGPT plan access](chatgpt-plan.md): current official plan-use support,
  identity versus inference permission, native access limits, preview request
  restrictions, and shared allowance.
- [User-owned API providers](byok-providers.md): distinct APIs, credential
  handling, recipient and retention differences, routing, prices, and recovery.
- [Implementation plan](implementation-plan.md): bounded implementation slices,
  privacy boundaries, observable states, and validation requirements.

## Feature and journey ownership

| Area | Features | Journeys |
| --- | --- | --- |
| Route, scope, conversation, and insights | F-160–F-163 | J-110–J-113 |
| Context, output validation, history, and periodic reviews | F-164–F-167 | J-114–J-117 |
| Apple local readiness, sessions, structured tools, and capacity | F-180–F-183 | J-090–J-093 |
| Conditional ChatGPT plan connection | F-184–F-187 | J-094–J-097 |
| Conditional Apple cloud connection | F-188 | J-098 |
| Keys, three API adapters, capabilities, and cost recovery | F-190–F-195 | J-100–J-105 |

Each entry has its own description in the [feature registry](../features/README.md)
and complete recovery path in the [journey registry](../journeys/README.md).
Existing F-011/F-014–F-016 own assisted capture, F-050 owns reviewed budget
allocation, F-051 owns contextual analysis, and F-076 owns shared AI consent and
usage controls. F-148 owns deterministic financial facts. The new entries reuse
these contracts instead of defining another ledger or fact calculator.

## Decisions and evidence limits

The [product decisions](../product-decisions.md) select EN/RU, target markets
EU/US/RF/Georgia, no operator backend, and both user-funded and app-funded
services. Preserve those decisions when selecting a model. Each route still
needs native authorization, regional/language capability, provider policy,
retention, entitlement, usage and spending evidence. A backend-dependent route
stays unavailable. Review history and synchronized results follow
[security and recovery](../architecture/security-and-recovery.md).
Provider terms and prices can change; recheck the dated sources before each
implementation decision and material adapter update.

Documentation research proves published contracts only. Native authorization,
actual device generation, cloud entitlement, account quota, and provider
retention enforcement remain unverified. These catalog entries do not select a
production SDK, proxy, embedding service, or new platform target.
