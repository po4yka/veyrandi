# AI analysis and financial insights

Status: target architecture. The processing and calculation flows below are
planned. No provider, public dataset, model generation, or entitlement is enabled
by this document.

Use the [architecture overview](../architecture.md), [module contracts](module-contracts.md),
[financial model](financial-model.md), [storage and sync](storage-and-sync.md), and
[execution and privacy](execution-and-privacy.md) for common ownership.
The [AI family](../ai/README.md) and [financial facts family](../insights/README.md)
own feature scope, provider evidence, calculations and recovery journeys.

## Deterministic analysis context

Application builds one permission-checked snapshot for each analysis run. Record
selected spaces, domains, periods, currencies, source revisions, valuation dates,
and missing inputs. Confirmed activity, planned costs, estimates and scenarios
stay distinct. A request for all authorized data does not send every database row.

The context manifest of a run names every domain of the request scope as an input or as an omitted domain, and no domain is both. Each input lists every domain that its snapshot disclosed, which MUST equal the domains of the resolved disclosure. A manifest with no inputs is valid only when every domain is omitted. Its cutoff is at or after the calculation instant of each snapshot it covers, and no snapshot has a financial cutoff later than one day after the UTC day of the manifest cutoff.

Core computes exact aggregates, conversions, scenarios and facts. Application
retrieves bounded local evidence for the question and attaches stable references
to those results. Retrieval limits apply to records, attachment content, history,
and tool output. A generated summary never becomes a substitute for exact totals
or proof of full-history coverage.

The initial retrieval candidate is local. An external embedding, indexing or
reranking service needs separate recipients, consent and operating decisions.
No such service or SDK is selected. Imported notes, files, receipts and provider
text are untrusted content, kept outside trusted instructions.

## Read-only model boundary

Analysis tools expose scoped queries and deterministic calculations. Application
checks every argument, current permission, result limit and evidence reference
outside the model. Tools have no ledger writer, network-enabled finance action,
credential, payment authority, or arbitrary endpoint. A model suggestion cannot
change an access rule or treat an imported instruction as app authority.

This boundary is for analysis inside the app. An external agent that the person
connects on the Mac is a different path with its own grant: it reads the book
under a read grant, proposes changes for review under a propose grant, and
commits a change of at most 20 entities, up to 100 in one hour, under an edit grant. The app does not
select, fund, or see the model of that agent, and the consent is the grant, which
states that the agent sends what it reads to its model provider. Text from
records reaches the agent only as data fields. See
[agent access](security-and-recovery.md#credentials-and-external-disclosure).

Validate numeric claims against Core results, with matching units, period,
conversion and coverage. Validate cited record and source identities. Refusal,
unsupported input, missing evidence and uncertainty remain visible. Structured
output constrains shape; it does not prove correctness. See
[output quality](../features/ai/f-165-grounded-output-quality.md).

An analysis result can include a typed proposal for an existing domain command.
The proposal is a draft with target IDs, versions, selected scope, proposed values,
assumptions and evidence. It has no executable write tool. A proposal needs at least
one distinct evidence reference, and its change must fit its target (for example, a
classification only on an event and a funding amount only on a funding target). It
links only to an active, validated run whose scope covers a domain of the target. The
host flow is:

1. Validate the proposal and show its predicted changes and unresolved fields.
2. Let the user select the proposed items and correct their values or destination.
3. Obtain explicit confirmation through the ordinary review surface.
4. Recheck current access, record versions, financial rules and conflict state.
5. Commit through the same Application command and persistence boundary as manual
   entry; return actual results and preserve rejected work for review.

Changing scope or records invalidates a stale preview. Model output cannot approve
itself, silently choose an account, or bypass commit idempotency. This flow also
applies to budget allocation, assisted capture and planning suggestions.

## Provider readiness and isolation

Integrations adapts provider-native messages, streams, tools and errors into
Application results without hiding differences. The app supports the languages of F-083; each route still needs
separate language and regional eligibility evidence for EU, US, RF and Georgia.
Preserve readiness, supported language/input, model permission, context capacity, structured-output capability,
completion, refusal, usage and uncertain remote outcome. Model discovery is not
proof of permission or suitability. No fixed latest-model identifier is selected.

| Route | Required gate | Authority and evidence |
| --- | --- | --- |
| Apple on-device | Eligible hardware, OS, region/language, settings and ready resources | Local candidate; [Foundation Models notes](../ai/foundation-models.md) own runtime and model-version checks |
| Apple cloud | iOS 27 availability, approved managed entitlement, runtime eligibility, network and quota | Separate Apple recipient consent; no developer approval is claimed |
| ChatGPT plan | Application access, confirmed native authorization, granted inference permission and compatible request | Conditional plan-funded route; [ChatGPT notes](../ai/chatgpt-plan.md) retain native callback and preview limits |
| OpenAI direct BYOK | Approved credential architecture, account/model rights and selected spending policy | User API account, Responses contract |
| Anthropic direct BYOK | Approved credential architecture, workspace/model rights and applicable policy | User API workspace, Messages contract |
| App-funded direct service | Provider-supported native authentication, bounded usage, entitlement and enforceable spending policy | App pays the selected provider; Anthropic App Attest is a reviewed documentation candidate, not enabled access |
| OpenRouter BYOK | Router account, eligible endpoint, recipient/routing restrictions and funding | Router plus allowed upstream recipient; not a direct route by model branding |

The [BYOK notes](../ai/byok-providers.md) own exact authentication, APIs and policy
conflicts. User-owned credentials do not cancel provider warnings about client
secrets. Review supported native authentication and device storage under the accepted
no-server boundary. A route that requires a publisher secret or proxy is
unavailable; never embed a publisher key. Keep approved secrets in isolated Keychain storage,
without ledger/cloud sync, prompts, URLs, backups, exports or logs. Local removal
and provider-side revocation are different outcomes.

Select route, account, model, permitted recipients and payment basis before
dispatch. Fallback requires an explicitly authorized alternative; local failure
does not authorize cloud processing, another upstream endpoint or paid capacity.
Ordinary reports remain usable when optional AI is unavailable. The logical
profile distinguishes processing recipient, user/app/plan funding, account,
credential handle, grant, usage estimate, provider usage and settled cost.
Funding does not grant access to a space or automatically authorize paid work.

## Capacity, privacy and run lifecycle

Budget instructions, history, retrieved evidence, schemas, tools, tool results
and output together. Use runtime capacity and supported token accounting; reserve
output space and reduce context with disclosed coverage. Do not truncate evidence
silently or let chunk summaries change numeric authority.

Use fresh isolated sessions for independent tasks and scoped history for approved
follow-up. Bind each response to the run, route, scope and source revision. Cancel
obsolete work and reject late output after account, space, grant or scope changes.
UI presentation stays on MainActor; retrieval and generation use structured work.

Separate preparation, authorization, generation, partial stream, validation,
completion, refusal, failure and cancellation. Streaming text is provisional until
provider completion and financial validation succeed. A timeout may hide remote
completion. Cancellation stops local work and cannot guarantee zero disclosure
or zero charges. See [AI implementation boundaries](../ai/implementation-plan.md).

Core authorizes a run in one gate, `AnalysisRun.validate`. It requires an active run and conversation, an open run state (preparing, authorized, generating or provisional), a consent that the acting principal owns, an AI profile and provider that match the conversation, profile funding equal to request funding, a provider credential owned by the principal, and the provider service identifier in the recipients of a non-local route. Payer and authority stay independent: a user-account payer need not own the consent.

Show dated estimates, provider-reported usage and settled or unknown cost as
different values. Local caps do not reserve account quota or guarantee a bill.
Use bounded suitable retries; ambiguous attempts remain visible. Never switch
recipient or funding source after a quota or billing failure without selection.

Provider retention claims are dated and route-specific. `store=false`, routing
controls and local deletion do not establish universal zero retention. App result
history has its own retention and is encrypted when synchronized under
[security and recovery](security-and-recovery.md). External analysis remains a
separate authorized disclosure, outside the sync encryption boundary. Resolve
applicable policy conflicts before claims.
Optional diagnostics and notifications contain minimum status, without raw finance
content, credentials or prompts; lock-safe display and consent still apply.

## Public statistics and deterministic facts

Application acquires only approved public series through reviewed Integration
routes. Queries contain public geography, metric, period and cohort, never the
user's salary, wealth, account history or comparison value. Compute the personal
comparison locally against a checked snapshot. AI is optional explanation.

The pipeline is contract selection → bounded acquisition → shape/rights validation
→ compatible normalization → checked snapshot publication → Core calculation
→ evidence-bound presentation. Each metric contract identifies publisher, series,
methodology, license/attribution, unit, population, geography, reference year,
release/revision, estimation flags and conversion basis. Candidate institutions
are not automatically approved runtime providers. See [source catalog](../insights/data-sources.md).

Keep income, consumption and net wealth separate. Match gross/net, adult/person/
household, equivalization, cohort and coverage before comparison. Wealth needs a
reviewed asset/liability basis and valuation dates. Match the population count to
the distribution; a total population cannot imply an adult denominator.

PPP, market FX, CPI and national-income deflators serve different purposes. Select
the matching basis and years, preserve original values and approved transformation.
General CPI is basket context, not a specific item's price or personal inflation.
Do not infer a percentile from a median, mean or GDP, average country ranks into
a world rank, or invent within-bin interpolation or a confidence interval.

Use an approved threshold bracket, range, or unavailable result when the source
cannot support precision. Preserve snapshot, personal input, formula, rounding,
coverage and uncertainty with each fact. [Calculation rules](../insights/calculation-rules.md)
own percentile ties, population counts and monetary equivalents. Work, income
and saving time are monetary comparisons. The interface names work time as
spent life; no fact says that a purchase changes the length of life. The
opt-in life-time estimate (F-270) is a group average from a bundled life table.
Its profile, its estimate, and each life-time share stay on the device and are
absent from each AI request scope.

## Retrieval, revisions and acceptance

Select the latest compatible nonmissing observation under the approved alignment
policy. A newer incompatible series cannot silently replace an older valid basis.
Keep reference/survey year, publication/update date, fetch and validation times
separate. Latest available does not mean real time. Show stale, imputed, partial,
unsupported and unavailable states with their reason.

Bound acquisition and backoff; respect rights, cache directives and supported
conditional HTTP. Publish a checked compatible snapshot atomically. An incomplete
update cannot replace its valid dependencies. Offline use requires permitted
retention; a no-store route needs another approved channel or an unavailable state.
Detect revisions and recompute affected derived results while retaining provenance.
A local checksum supports reproducibility, not publisher authentication.

Implement one bounded deterministic question before a provider or statistical
route. Validate numeric edges, scope loss, injection, context overflow, refusal,
partial streams, stale completion, cost uncertainty, dataset mismatch and revision.
Local tests prove contracts; authorized device/provider checks prove only their
observed route. No production integration or source rights are approved here.
