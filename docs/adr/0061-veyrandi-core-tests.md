# 0061. Decisions in VeyrandiCoreTests

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### Analysis cutoff

- A manifest cutoff with one day of slack covers every UTC offset. The run therefore needs no time zone to accept the financial cutoff. (`Tests/VeyrandiCoreTests/Integration/AnalysisRecordsTests.swift`)

### Budget pace

- The per-day spending must agree with the period total of BudgetEngine.evaluate. The pace chart draws the first and the readout shows the second. (`Tests/VeyrandiCoreTests/BudgetDailySpendingTests.swift`)
- Each planned payment counts in full on its due day. The rest of the limit spreads evenly by calendar day, and every value is exact (owner decision 2026-11-09). (`Tests/VeyrandiCoreTests/Planning/Budget/BudgetEvenPaceTests.swift`)

### Budget spending

- An account rule counts a retained deposit as consumption of the account that held it. The deposit movement is neutral, but the money is spent. (`Tests/VeyrandiCoreTests/Planning/Budget/BudgetSpendingTests.swift`)

### Card funding

- Card repayment evidence must tie the credited card part to the requested actual, not to any sibling payment. (`Tests/VeyrandiCoreTests/FinancialCalculations/CardPaymentEvidenceTests.swift`)

### Cash flow

- A retained deposit is an expense of the account that held it. It moves no cash (F50). (`Tests/VeyrandiCoreTests/FinancialCalculations/FinancialReportCashFlowTests.swift`)
- A retention on a unit of another currency moves no money, so the report needs no rate. (`Tests/VeyrandiCoreTests/FinancialCalculations/FinancialReportCashFlowTests.swift`)
- An empty movement list has no direction. It must not read as income and expense together. (`Tests/VeyrandiCoreTests/FinancialCalculations/FinancialReportCashFlowTests.swift`)

### Cash retention

- The cash of a deposit leaves with its exposure (F50). A later retention moves no cash and consumes no lot. (`Tests/VeyrandiCoreTests/Analytics/CashRetentionDepositTests.swift`)
- A unit without any movement holds nothing, so an unknown opening hides nothing. (`Tests/VeyrandiCoreTests/Analytics/CashRetentionTests.swift`)

### Context report

- The report applies a cap on shares. The full-total rule belongs to ContextLink.validateFullyApportioned. (`Tests/VeyrandiCoreTests/FinancialCalculations/ContextReportTests.swift`)

### Cost basis

- A distribution does not change the quantity. It belongs to the asset held at the start of its date, in either ID order. (`Tests/VeyrandiCoreTests/Capital/CostBasisHistoryValidationTests.swift`)
- Two sells on one date replay in the order they were recorded, whatever their IDs. Acceptance allocates the later sell against what the earlier sell left. (`Tests/VeyrandiCoreTests/Capital/HistorySameDaySellOrderTests.swift`)
- A distribution belongs to the asset held at the start of its date, so record IDs do not decide if it counts. (`Tests/VeyrandiCoreTests/Capital/HoldingSameDayActionTests.swift`)

### Cost totals

- The flag required decides completion only. An optional cost stays in the totals, so an unknown price keeps the totals unknown. (`Tests/VeyrandiCoreTests/Planning/CostRequiredTests.swift`)

### Coverage validation

- When several coverage items are invalid, the error comes from the lowest identifier. The result is the same on every run. (`Tests/VeyrandiCoreTests/Planning/CoverageValidationTests.swift`)

### Currency

- A precision that differs from the catalog cannot be built. One code never has two precisions. (`Tests/VeyrandiCoreTests/Calculation/ExchangeSelectionTests.swift`)

### Debt engine

- A waiver does not offset interest growth. Negative amortization stays visible. (`Tests/VeyrandiCoreTests/Capital/DebtPayoffAmortizationTests.swift`)
- A waiver can leave calculated interest below one minor unit. The user never entered that interest. (`Tests/VeyrandiCoreTests/Capital/DebtPayoffCalculationTests.swift`)
- An overpaid interest credit does not offset later interest. Later interest is charged in full. (`Tests/VeyrandiCoreTests/Capital/DebtPayoffCreditTests.swift`)
- A payment posts interest in whole minor units. The minimum payment is capped by the posted total, not by unposted interest. (`Tests/VeyrandiCoreTests/Capital/DebtPayoffPostedInterestTests.swift`)
- Interest of a non-additive 30/360 day count must not depend on dates that change no balance. (`Tests/VeyrandiCoreTests/Capital/DebtPayoffSegmentTests.swift`)

### Deposit engine

- A trashed record needs an update time at or after its removal time. (`Tests/VeyrandiCoreTests/Capital/DepositReceivedInterestTests.swift`)
- A monthly capitalization day that a month lacks is clamped to the last day of that month. (`Tests/VeyrandiCoreTests/Capital/DepositScenarioTests.swift`)
- Net daily interest rounds to minor units before it joins the balance. The rest is carried to the next day. (`Tests/VeyrandiCoreTests/Capital/DepositScenarioTests.swift`)
- A capitalization on the day a term changes uses the term still in force on the day before. (`Tests/VeyrandiCoreTests/Capital/DepositScenarioTests.swift`)
- Capitalization every second month counts from the opening date. (`Tests/VeyrandiCoreTests/Capital/DepositScenarioTests.swift`)

### Deposit returns

- The cash of a deposit return is the exact total less the cash of earlier returns. A return's own rounding can differ from that, so 33.33 USD with 30.50 EUR fails. (`Tests/VeyrandiCoreTests/Ledger/DepositReturnCashTests.swift`)

### Deposits

- A deposit leaves cash once, with its exposure. A return brings cash back. A retention moves no cash and turns the retained part of the exposure into consumed cost. (`Tests/VeyrandiCoreTests/Planning/Remaining/DepositRetentionTests.swift`)

### Entity ordering

- Stable tags decide the sort order, not the declared names. (`Tests/VeyrandiCoreTests/Calculation/EntityStableTagTests.swift`)

### Forecast floor

- The floor is one reporting amount for all money. A native currency path therefore has a floor of zero, and its floor shortage is its deficit. (`Tests/VeyrandiCoreTests/Planning/ForecastRunBoundaryTests.swift`)

### Funding deposits

- The funding that paid a deposit is consumed by the deposit exposure. A retained deposit moves no money. (`Tests/VeyrandiCoreTests/Planning/FundingConsumptionTests.swift`)

### Funding reserves

- A mutation that leaves a reserve unchanged needs no exchange rate for the reserve minimum. Only a change to the reserve needs the rate. (`Tests/VeyrandiCoreTests/Planning/FundingAcceptanceBoundaryTests.swift`)
- Reserve checks keep a fixed order. A reserve without a rate is a gap before its source is read, and the first failing source fails the run. (`Tests/VeyrandiCoreTests/Planning/FundingEngineTests.swift`)

### Funding uses

- Stored uses above the amount of a corrected record do not count. The funding run names the record in inactiveConsumption (owner decision 1). (`Tests/VeyrandiCoreTests/Planning/FundingAcceptedUseTests.swift`)
- A record corrected below its consumed total keeps its uses, but they do not count. The funding run reports the record as inactive (owner decision 1). (`Tests/VeyrandiCoreTests/Planning/FundingConsumptionTests.swift`)

### Habit review

- A habit rule version is a record revision. A stated estimate freezes the past value, so a later baseline edit does not change it. (`Tests/VeyrandiCoreTests/FinancialCalculations/HabitReviewTests.swift`)

### Installment schedule

- The annuity rounds to the scale of the currency, and interest rounds per period. The last payment absorbs the difference. (`Tests/VeyrandiCoreTests/Capital/InstallmentAmortizationTests.swift`)
- Expected payments come from a 200-digit decimal calculation outside the project. They round half-even to cents. (`Tests/VeyrandiCoreTests/Capital/InstallmentAnnuityAmortizationTests.swift`)

### Investment

- A holding after a conversion keeps the earlier split of its target. A valuation must not use an older quote. (`Tests/VeyrandiCoreTests/Capital/InvestmentConversionChainTests.swift`)

### Life records

- Links to another space are rejected when the record is created. Command validation, not the record, checks that the linked record exists. (`Tests/VeyrandiCoreTests/Life/LifeRecordReviewTests.swift`)

### Money rounding

- Converted days keep exact amounts, so they add up to the exact period spending. Rounding to cents would break the sum. (`Tests/VeyrandiCoreTests/BudgetDailySpendingTests.swift`)
- Portions of a foreign payment share the rounded total by the largest remainder. The tie goes to principal. (`Tests/VeyrandiCoreTests/Capital/DebtForeignPortionTests.swift`)
- The converted total rounds once. Rounding each portion half-even gives different parts. (`Tests/VeyrandiCoreTests/Capital/DebtForeignPortionTests.swift`)

### Obligation coverage

- Coverage above a corrected record pays nothing, and the status names that coverage (owner decision 1). (`Tests/VeyrandiCoreTests/Planning/ObligationCalendarStatusTests.swift`)

### Plan commitments

- The owner names the plan of a commitment. The calculation does not default to the root plan. (`Tests/VeyrandiCoreTests/Planning/Remaining/PlanActualCommitmentTests.swift`)

### Plan links

- A link to a removed record stays, pays nothing, and is reported (owner decision 1). (`Tests/VeyrandiCoreTests/Planning/Remaining/PlanActualLinkCostTests.swift`)
- A record corrected below the total of its links leaves every link inactive, and the result names the links (owner decision 1). (`Tests/VeyrandiCoreTests/Planning/Remaining/PlanActualLinkCostTests.swift`)
- Links above the record amount pay nothing, and each one is a gap (owner decision 1). (`Tests/VeyrandiCoreTests/Planning/Remaining/RemainingPlanRegressionTests.swift`)

### Portfolio return

- The solver sums flows by date before it counts sign changes. The raw order can change sign more often. (`Tests/VeyrandiCoreTests/Analytics/PortfolioReturnTests.swift`)
- The residual helper cannot throw through this boundary. The test pins the fail-closed result of the nearest reachable case. (`Tests/VeyrandiCoreTests/Analytics/PortfolioReturnTests.swift`)
- A flow below the quantization step of the largest flow quantizes to zero. The result stays inside the asserted error. (`Tests/VeyrandiCoreTests/Analytics/PortfolioReturnTests.swift`)

### Privacy manifest

- The test calls clock_gettime_nsec_np. The static analyzer does not see this C API use, so the required-reason API review must cover it. (`Tests/VeyrandiCoreTests/FinancialCalculations/ReportScaleTests.swift`)

### Report groups

- Group order is part of the report contract. Days use calendar order, currencies use code order, purposes use declaration order, and references use id order with the absent key first. (`Tests/VeyrandiCoreTests/FinancialCalculations/FinancialReportGroupOrderTests.swift`)

### Report totals

- Report totals stay exact rationals. When the sum passes the 4096-digit rational limit, the calculation fails with a typed error and returns no partial report. (`Tests/VeyrandiCoreTests/FinancialCalculations/FinancialReportExactLimitTests.swift`)

### Report validation

- A report validates only the links its query can use: links of selected tags and selected contexts. A stale link of anything else must not fail the report. (`Tests/VeyrandiCoreTests/FinancialCalculations/ReportSelectionScopeTests.swift`)
- When two selected links are invalid, the report error comes from the link with the lower event id. The error must be the same on every run. (`Tests/VeyrandiCoreTests/FinancialCalculations/ReportSelectionScopeTests.swift`)

### Scale tests

- The guard measures the CPU time of the calling thread, because machine load adds wall-clock time but almost no CPU time. The 30 s limit is above the linear cost (9 s) and below the cost of rebuilding the category lookup for each row (43 s). (`Tests/VeyrandiCoreTests/FinancialCalculations/ReportScaleTests.swift`)

### Subscription normalization

- Normalization is dated at the earlier of the cutoff and the period end. (`Tests/VeyrandiCoreTests/Planning/Remaining/SubscriptionCostLifecycleTests.swift`)
- An ended subscription costs a known zero. A hole between price terms stays a gap. (`Tests/VeyrandiCoreTests/Planning/Remaining/SubscriptionCostLifecycleTests.swift`)

### Subscription slots

- The nominal slot date selects the price term and is the reported date. A postponed slot keeps both. (`Tests/VeyrandiCoreTests/Planning/Remaining/SubscriptionCostLifecycleTests.swift`)
