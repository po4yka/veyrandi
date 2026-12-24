# 0005. Decisions in Analytics

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiCore: Cash retention

- Only units of liquid-funding accounts with financial effect take part, never credit accounts. Other units are outside the system. (`Sources/VeyrandiCore/Domain/Analytics/CashRetentionEngine.swift`)
- Spending that no earlier cash covered is unmatched. A later receipt clears the deficit but not this record. (`Sources/VeyrandiCore/Domain/Analytics/CashRetentionModels.swift`)
- precedes is a total order that does not depend on input order: dated receipts oldest first, then other origins by kind, then identifier bytes. (`Sources/VeyrandiCore/Domain/Analytics/CashRetentionQueue.swift`)
- Within a financial day, replay runs receipts, then principal transfers, then spending, so the entry order of the same facts never changes the result. Each class orders by event recorded time, event ID bytes, then movement ID bytes. (`Sources/VeyrandiCore/Domain/Analytics/CashRetentionStep.swift`)
- A zero movement, such as the neutral movement of a retained deposit, moves no cash. (`Sources/VeyrandiCore/Domain/Analytics/CashRetentionStep.swift`)
- A balance without an opening anchor lacks the unknown opening balance, used or not. (`Sources/VeyrandiCore/Domain/Analytics/CashRetentionSummary.swift`)
- Consumption gaps use the predicate of the summaries, so a gap never describes an item they leave out. (`Sources/VeyrandiCore/Domain/Analytics/CashRetentionSummary.swift`)
- Without reviewed weights only a one-to-one leg pair has an order-free allocation. Pooling several legs by identifier would give the older lots to an arbitrary leg. (`Sources/VeyrandiCore/Domain/Analytics/CashRetentionTransfers.swift`)
- bridge pools the lots from the source legs in a canonical order. Each destination leg gets its share of every pooled lot. Weights fix the amounts, so no leg identifier decides. (`Sources/VeyrandiCore/Domain/Analytics/CashRetentionTransfers.swift`)

### VeyrandiCore: Financial equivalents

- A positive rate cannot change a sign, so the native amount decides before any conversion. (`Sources/VeyrandiCore/Domain/Analytics/FinancialEquivalentModels.swift`)

### VeyrandiCore: Numerical contracts

- AnalyticScalar is a finite binary estimate. It has no implicit conversion to accepted money. (`Sources/VeyrandiCore/Domain/Analytics/AnalyticScalar.swift`)
- Bisection requires that the caller asserts continuity and valid evaluation errors. (`Sources/VeyrandiCore/Domain/Analytics/BracketedRootSolver.swift`)
- NumericalInterval holds ordered finite bounds. It is not a statistical confidence interval. (`Sources/VeyrandiCore/Domain/Analytics/NumericalEstimate.swift`)
- The caller asserts that the true evaluation is within the bounds of NumericalEstimate. (`Sources/VeyrandiCore/Domain/Analytics/NumericalEstimate.swift`)
- Growth quantizes to scale 20 with half-even rounding. Exact products of unrelated fractions outgrow the 4096-digit limit after a few hundred periods. (`Sources/VeyrandiCore/Domain/Analytics/PortfolioReturnModels.swift`)
- The caller asserts that this absolute bound covers normalized coefficient rounding, libm power evaluation, and accumulation. It is not statistical uncertainty. (`Sources/VeyrandiCore/Domain/Analytics/PortfolioReturnMoneyWeighted.swift`)
- derivativeMagnitudeLowerBound bounds the magnitude of NPV', which is negative for a negative-first flow pattern. (`Sources/VeyrandiCore/Domain/Analytics/PortfolioReturnMoneyWeighted.swift`)
- A relative-only tolerance shrinks with the root, so it cannot locate a return of zero. The tolerance needs a positive absolute part. (`Sources/VeyrandiCore/Domain/Analytics/PortfolioReturnMoneyWeighted.swift`)
- Quantizing to 15 decimals can drop the only flow of one sign. No root can then be bracketed. (`Sources/VeyrandiCore/Domain/Analytics/PortfolioReturnMoneyWeighted.swift`)
- A found root is conditional evidence. It does not establish uniqueness. (`Sources/VeyrandiCore/Domain/Analytics/RootEstimate.swift`)

### VeyrandiCore: Portfolio return

- The cutoff check of every period comes before any conversion gap, so a missing rate is reported last. (`Sources/VeyrandiCore/Domain/Analytics/PortfolioReturnModels.swift`)
- One sign change in the date-ordered net flows leaves at most one positive root for r > -1. (`Sources/VeyrandiCore/Domain/Analytics/PortfolioReturnMoneyWeighted.swift`)

### VeyrandiCore: Statistics

- below holds source-approved bounds for strictly below. It is not an inclusive empirical CDF. (`Sources/VeyrandiCore/Domain/Analytics/DistributionThresholds.swift`)
- A contract ties its unit kind to its metric, so equal metrics also give equal unit kinds. (`Sources/VeyrandiCore/Domain/Analytics/StatisticalMetricContract.swift`)

### VeyrandiUI: Analytics

- NativeAnalyticsRouteView resolves its subject from the current result, so a recalculation refreshes the page. A missing result or subject shows the recovery page. (`Sources/VeyrandiUI/Analytics/NativeAnalyticsReportPages.swift`)
- The Analytics stack owns one session. A pushed report then reads the same scope as the root. The own snapshot session lets the Overview pages draw that scope. (`Sources/VeyrandiUI/ReportSummary/NativeAnalyticsSession.swift`)
- A source edit keeps the figures of the same scope on screen while the session recalculates. (`Sources/VeyrandiUI/ReportSummary/NativeAnalyticsSession.swift`)
- The spectrum takes its groups from the grouping of the category strip and the Flow chart, so the three marks agree. When that grouping is not available, the spectrum shows the first five categories with no percent, as an incomplete total. (`Sources/VeyrandiUI/Analytics/NativeAnalyticsLead.swift`)
- The Other group of the spectrum opens the Categories report, because Other has no records page in Analytics. Uncategorized opens the records with no category. (`Sources/VeyrandiUI/Analytics/NativeAnalyticsLead.swift`)

### VeyrandiUI: Analytics calendar

- The week start of the example book is Monday. Otherwise the person calendar sets it. (`Sources/VeyrandiUI/Analytics/NativeAnalyticsLead.swift`)

### VeyrandiUI: Analytics display

- A converted or rounded figure inside a sentence or a caption keeps its approximate mark. The comparison sentence names the two weeks once and has no line break inside a figure. (`Sources/VeyrandiUI/Analytics/NativeAnalyticsLead.swift`)

### VeyrandiUI: Analytics filters

- Through never precedes From. A later From keeps the custom range on. (`Sources/VeyrandiUI/Analytics/NativeAnalyticsCategoriesPage.swift`)
- The result of an earlier filter is never shown under the chips of the current one. (`Sources/VeyrandiUI/ReportSummary/NativeAnalyticsSession.swift`)

### VeyrandiUI: Hidden mode

- Filters and accounts name where the money went. Without amounts they change nothing, so hidden mode removes the filter bar. (`Sources/VeyrandiUI/Analytics/NativeAnalyticsCategoriesPage.swift`)

### VeyrandiUI: Insights

- The opened state belongs to one space on this device. A new space starts with every insight new. (`Sources/VeyrandiUI/ReportSummary/NativeInsightNewMark.swift`)
