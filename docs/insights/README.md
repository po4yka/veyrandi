# Personal financial facts

Status: mostly in the app. This family has 15 features in the
[feature registry](../features/README.md), which gives the status of each one. It
covers personal comparisons and cost context, including open-statistics retrieval.
The income comparison, the three statistical sources, the time equivalents, and the
saved facts are in the app.

## Fact types

| User question | Planned result and qualification | Owner |
| --- | --- | --- |
| How does my income compare in my country or worldwide? | A supported income percentile or band, with matching gross/net, period, population and household basis. | F-140/F-141 |
| Am I among the wealthiest or least wealthy? | A net-wealth position from assets minus liabilities and a compatible wealth distribution. Income cannot establish wealth. | F-140/F-142 |
| How many people have less? | An approximate count or interval among the source's covered population. Adult data describes adults; country data cannot imply worldwide coverage. | F-143 |
| How much work or salary did this purchase represent? | Work hours or named salary periods using the selected earning basis. The interface names work time as life that the person spent; no text says that a purchase shortens life. | F-144 |
| How long would saving for it take? | A separate estimate using positive saving capacity, not total salary. | F-145 |
| What do repeated small costs add up to? | Observed totals or labeled projections with horizon, price and income assumptions. | F-146 |
| What does the amount mean in another period or place? | Qualified basket, inflation or purchasing-power context; no invented specific-item prices. | F-147 |
| How do I inspect and control these facts? | Explainable cards, saved snapshots, optional summaries, topics, privacy and share preview. | F-148/F-149 |
| Where do current inputs come from? | Approved metric/source contracts, retrieval and revision control, compatible normalization, freshness and uncertainty. | F-150–F-153 |
| How does this cost compare with the life time that probably remains? | For a person who opts in: a group estimate of remaining life time from a bundled life table, as a median with a 10th to 90th percentile range, and the work time of a cost as a share of it. This is a population average, not a personal forecast; no text says that a purchase shortens life. | F-270 |

## Feature descriptions

| ID | Feature | Outcome |
| --- | --- | --- |
| F-140 | [Comparison profile and basis](../features/insights/f-140-comparison-profile-and-basis.md) | Prepare a compatible value before comparison with a population distribution. Keep income, consumption, and net wealth as separate measures. |
| F-141 | [Income distribution position](../features/insights/f-141-income-distribution-position.md) | Show how a compatible income value compares with a supported country or global income distribution. Explain the estimated position and the limits of its evidence. |
| F-142 | [Net wealth distribution position](../features/insights/f-142-net-wealth-distribution-position.md) | Compare reviewed net wealth with a supported country or global wealth distribution. Keep this stock measure separate from income over a period. |
| F-143 | [Population reach and cohorts](../features/insights/f-143-population-reach-and-cohorts.md) | Translate a supported distribution position into an estimated population range. Explain whose values are below or above the reviewed value. |
| F-144 | [Purchase and period-cost wage equivalents](../features/insights/f-144-purchase-wage-equivalents.md) | Explain purchase or period cost as an earnings equivalent, named as life time that the person spent. No text says that a purchase shortens life. |
| F-145 | [Savings and disposable-income time equivalents](../features/insights/f-145-savings-time-equivalents.md) | Explain how many stated saving periods a cost represents, separately from the work needed to earn its full price. |
| F-146 | [Cumulative costs and alternative-use scenarios](../features/insights/f-146-cumulative-cost-scenarios.md) | Put repeated costs in context and compare future uses with explicit assumptions. |
| F-147 | [Published cost and purchasing-power context](../features/insights/f-147-published-cost-context.md) | Explain a recorded amount with comparable published statistics and price indexes. |
| F-148 | [Personal financial fact feed](../features/insights/f-148-personal-fact-feed.md) | Present interesting financial comparisons with an inspectable calculation and enough context to understand what each statement means. |
| F-149 | [Fact privacy and user controls](../features/insights/f-149-fact-privacy-controls.md) | Let the user enjoy personal comparisons while controlling sensitive inputs, notifications, and disclosure. |
| F-150 | [Statistical source catalog and metric contracts](../features/insights/f-150-statistical-source-contracts.md) | Define which public statistical series can support a financial fact and what each series actually measures. |
| F-151 | [Statistical retrieval, updates, and offline use](../features/insights/f-151-statistical-data-retrieval.md) | Retrieve approved public statistics without replacing a valid result with incomplete, incompatible, or unauthorized data. |
| F-152 | [Statistical normalization and comparability](../features/insights/f-152-statistical-comparability.md) | Align a user's selected financial basis with public statistics before calculating a comparison or time equivalent. |
| F-153 | [Statistical provenance, freshness, and uncertainty](../features/insights/f-153-statistical-provenance-and-availability.md) | Make every statistical fact understandable through its evidence, age, uncertainty, and limits of availability. |
| F-270 | [Life-time estimate](../features/insights/f-270-life-time-estimate.md) | Give an opt-in group estimate of remaining life time from a bundled life table, and show the work time of a cost as a share of it. The profile stays on the device. |

## Calculation and wording

The [calculation rules](calculation-rules.md) contain formulas and synthetic
examples for position, population counts, earning time, saving time, recurring
costs and inflation. A 2,400 purchase at 1,200 net monthly pay represents two
salary months. At 240 monthly saving pace it represents ten saving months.
These statements answer different questions. Local earning and saving equivalents
do not require a comparison country, public-statistics service, network, or AI.

A fact identifies the source's metric, statistical unit, geography, reference
year, vintage, personal basis, conversion, formula, rounding and uncertainty.
"Latest available" can still refer to an older survey year. A current salary
compared with an older distribution needs an explicit approved alignment and
an estimate label, or no rank. Mean/median/GDP cannot invent a percentile.
Incomplete personal assets, unsupported countries, or incompatible populations
produce an explanation instead of a made-up fact.

## Current public data

The [source catalog](data-sources.md) lists official candidate institutions,
access methods, measured sample responses, terms, and coverage gaps. Primary
research exports and response samples remain ignored. The public catalog has
statistical-source links, without references to other financial applications.
Open access does not select or approve a production provider or reuse license.

F-150–F-153 describe the complete lifecycle: approve a series and terms; fetch a
bounded public request or approved bulk release; validate its shape and units;
retain metadata; publish a checked snapshot; refresh under source limits; detect
revisions; preserve permitted offline data; recompute affected facts; and show
unavailable or stale states. Private salary, wealth and transactions remain local
by default and are not query parameters for public statistics.

## Complete paths and selected defaults

The [journey registry](../journeys/README.md#personal-financial-facts-and-open-statistics)
connects setup, country/world comparison, covered-population counts, purchase and
saving equivalents, recurring scenarios, context, explanation and privacy, and
source acquisition through correction or outage recovery.

F-083 lists the first-release languages; target markets are EU, US, Russia and Georgia.
Each country's compatible series, license and coverage still needs approval.
The [product baseline](../product-decisions.md) selects local private profiles,
explicit metric/household bases, source-supported bands, dated saved snapshots,
opt-in generic reminders and separate sharing preview. Source-specific cadence,
payload and retry limits are activation gates. Retrieval must work directly from
the device or a permitted bundled/user-provided release, without an application
backend. Unsupported comparisons remain unavailable.

Reuse [domain calculations](../domain-model.md) and the
[security contract](../architecture/security-and-recovery.md). A fact does not
change the ledger, move money, or estimate biological life.
