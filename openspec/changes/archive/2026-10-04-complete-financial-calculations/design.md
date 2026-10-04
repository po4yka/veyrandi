# Design

## Context

See proposal.md. Exact arithmetic, a common calculation read and completed accounting/calendar/forecast/funding are available. Remaining models need deterministic calculation boundaries.

## Decisions

Use public value seams grouped by domain: BudgetEngine, PlanCostEngine, SubscriptionCostEngine, GoalProgress; DebtEngine, DebtPayoffEngine, InstallmentEngine, DepositEngine, AssetPositionRun, CostBasisEngine, ValuationEngine and NetWorthEngine; PortfolioReturnEngine, CapitalGrowthEngine, StatisticalComparisonEngine and FinancialEquivalentEngine; FinancialReportEngine, CashRetentionEngine, CardRepaymentEngine and LifeCalculationEngine. The owner requested full remaining Core calculations; these are authorized public test boundaries. Each worker defines cohesive input/result values around these seams.

All results capture FinancialCalculationContext with CalculationReadBasis, cutoff, reporting currency and selected rate observations. FinancialCalculationResult retains formula version, typed value and explicit gaps. Public entry points check current basis. This is a trusted immutable read assertion, not access authorization or storage isolation. Existing CalculationEvaluator remains the snapshot execution boundary; domain outputs can be captured as resolved typed fields without weakening snapshot construction.

Use ExactRational/ExactQuantity for financial ratios and accumulations. Round only stated posting/display boundaries. Numerical return solving is a separate analytic result and never converts to a ledger movement. Conventional cash-flow sign patterns can support conditional uniqueness; nonconventional flows expose ambiguity. Use bounded bisection with explicit evaluation error instead of assuming convergence from a residual alone.

Dates retain selected roles. Accrual includes start and excludes end. actual365 means ACT/365 Fixed. Add explicit 30/360 ISDA, 30E/360 and 30U/360 names instead of ambiguous jurisdiction inference. Debt noncash settlement dates and deposit scenario timing are explicit new inputs. Direct model changes obey the pre-release rule, without compatibility adapters.

Quote and rate selection require explicit freshness policy. Statistical transformations require compatible contracts; source rights and production retrieval are not supplied by pure calculations. Mean/median cannot imply percentiles. Distinct financial identities resolve linked economic positions once.

Three workers own disjoint capital, planning and analytics source/tests/evidence. Parent owns shared calculation context, reports, life tools, cash retention, card integration, specs/docs and final publication. Every worker uses vertical TDD in a stable isolated package mirror and records observed commands. No correct guard is removed to manufacture red evidence. Others share the checkout and must not revert each other's work.

## Risks and limits

- Finite exact representation and computation ceilings: reject without partial accepted mutation.
- Missing rates, prices, source contracts or valuation boundaries: retain gaps and unavailable results.
- Nonconventional IRR, numeric conditioning and uncertain evaluator signs: retain ambiguity or solver failure.
- Linked cash/asset/debt representations: validate explicit identity and amount conflicts before totals.
- Pure value atomicity does not prove storage durability, UI, provider authority, encryption or live financial acceptance.

## Data policy

Change current unreleased models directly. No migrations or compatibility paths. Preserve user work and all pre-release warnings.
