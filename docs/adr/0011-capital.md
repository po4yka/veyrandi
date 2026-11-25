# 0011. Decisions in Capital

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiApplication: Account funding

- A changed account type starts from the standard Use for plan funding choice of that type. Credit and investment accounts never fund. (`Sources/VeyrandiApplication/Capital/NativeAccountCorrection.swift`)

### VeyrandiApplication: Capital growth

- The monthly contribution is added at the start of each month. A negative amount is a withdrawal. (`Sources/VeyrandiApplication/Capital/NativeCapitalGrowthProjection.swift`)
- taxPercent is the person's own rate on each month's positive gain. No statutory tax rule applies. (`Sources/VeyrandiApplication/Capital/NativeCapitalGrowthProjection.swift`)
- The projection runs on CapitalGrowthEngine. Recorded capital and net worth stay unchanged. (`Sources/VeyrandiApplication/Capital/NativeCapitalGrowthProjection.swift`)
- Adding months keeps the same day, or the last day of a shorter month. (`Sources/VeyrandiApplication/Capital/NativeCapitalGrowthProjection.swift`)

### VeyrandiApplication: Capital snapshots

- A snapshot keeps the figures of the Capital projection as they were. It moves no cash. (`Sources/VeyrandiApplication/Capital/NativeCapitalSnapshotPreparation.swift`)
- The automatic snapshots start with the last completed month. Later runs fill the missing months after that first snapshot. (`Sources/VeyrandiApplication/Capital/NativeCapitalSnapshotPreparation.swift`)

### VeyrandiApplication: Debt payoff

- Planned payments at the minimum payment never change the remaining amount. (`Sources/VeyrandiApplication/Capital/NativeDebtPayoffPreparation.swift`)
- clears is false when the minimum payments do not clear the debt inside the 600 month horizon. (`Sources/VeyrandiApplication/Capital/NativeDebtPayoffPreparation.swift`)
- The timeline is nil when the debt has no planned payments. The dates repeat monthly on the opening day after the cutoff. (`Sources/VeyrandiApplication/Capital/NativeDebtPayoffPreparation.swift`)
- next(of:) picks the earliest planned payment. Debts due on that day in the same currency add up. (`Sources/VeyrandiApplication/Capital/NativeDebtPayoffPreparation.swift`)
- monthly(onDayOf:after:count:) uses the anchor day and clamps to the end of a shorter month. (`Sources/VeyrandiApplication/Capital/NativeDebtPayoffPreparation.swift`)
- The plan does not include open debts of other currencies. The review says so. (`Sources/VeyrandiApplication/Capital/NativeDebtPayoffPreparation.swift`)
- Saving a payoff plan keeps the schedule beside the debt. It changes no balance and creates no payment. (`Sources/VeyrandiApplication/Capital/NativeDebtPayoffPreparation.swift`)
- sourceDigest holds the inputs of a retained schedule, with no revisions. A debt that opens after the save enters the digest on its opening date, so the plan then reads as changed. (`Sources/VeyrandiApplication/Capital/NativeDebtPayoffPreparation.swift`)
- The engine reports a minimum and an extra payment separately. rows merges them into one row per debt and date. (`Sources/VeyrandiApplication/Capital/NativeDebtPayoffPreparation.swift`)

### VeyrandiApplication: Debt plans

- Dated fees and rate changes are noncash changes of the debt plan. Each save uses its own identity. (`Sources/VeyrandiApplication/Capital/NativeDebtAdjustmentPreparation.swift`)
- A fee on or before the last settlement is refused, because it would change amounts that are settled. (`Sources/VeyrandiApplication/Capital/NativeDebtAdjustmentPreparation.swift`)
- A new rate closes the earlier rate on the previous day. A rate on the date of a term replaces it. A rate before the last term changes only up to the next term. (`Sources/VeyrandiApplication/Capital/NativeDebtAdjustmentPreparation.swift`)
- Incomplete debt input keeps its original currency and policy. It never creates cash. (`Sources/VeyrandiApplication/Capital/NativeDebtPreparation.swift`)
- NativeDebtInput.annualRate is for a debt with one rate. A later rate change uses its own dated review. (`Sources/VeyrandiApplication/Capital/NativeDebtPreparation.swift`)
- An effective settlement was reviewed against the principal and direction. They change only after the settlement is reversed. (`Sources/VeyrandiApplication/Capital/NativeDebtPreparation.swift`)
- The core accepts only a credit account as the balanced side of a linked repayment. (`Sources/VeyrandiApplication/Capital/NativeDebtPreparation.swift`)
- The linked liability account balances the principal portion, so that transfer is not an expense. (`Sources/VeyrandiApplication/Capital/NativeDebtRepaymentPreparation.swift`)

### VeyrandiApplication: Investments

- A ratio must be a finite decimal. An endless ratio has no exact quantity, so it needs a quantity correction. (`Sources/VeyrandiApplication/Capital/NativeInvestmentActionPreparation.swift`)
- A correction states a quantity at its date. Its lots replace the inventory at the start of that date. (`Sources/VeyrandiApplication/Capital/NativeInvestmentActionPreparation.swift`)
- Percent conversion stays at the Application boundary. The values are the editable original facts. (`Sources/VeyrandiApplication/Capital/NativeInvestmentOpeningValues.swift`)
- A quote edit or a new owner uses its own review. It is not a metadata correction. (`Sources/VeyrandiApplication/Capital/NativeInvestmentRetainedPreparation.swift`)
- The selected price values every holding of the asset. Every price stays in history. (`Sources/VeyrandiApplication/Capital/NativeQuoteSelectionPreparation.swift`)

### VeyrandiApplication: Ledger commands

- A successful dry run is not execution authority. (`Sources/VeyrandiApplication/Capital/NativeActionReversalPreparation.swift`)
- A successful dry run is not execution authority. (`Sources/VeyrandiApplication/Capital/NativeDebtSettlementChangePreparation.swift`)
- A successful dry run is not execution authority. (`Sources/VeyrandiApplication/Capital/NativeInvestmentActionPreparation.swift`)
- A retained intent gives display facts only. It grants no execution authority. (`Sources/VeyrandiApplication/Capital/NativeInvestmentRetainedPreparation.swift`)
- price restores display facts only from the original full trusted source. It creates no intent or authority. (`Sources/VeyrandiApplication/Capital/NativeInvestmentRetainedPricePreparation.swift`)
- A successful dry run is not execution authority. (`Sources/VeyrandiApplication/Capital/NativeInvestmentReversalPreparation.swift`)

### VeyrandiApplication: Money rounding

- total rounds the exact payment once, after it adds principal, interest and fees. (`Sources/VeyrandiApplication/Capital/NativeDebtPayoffPreparation.swift`)
- A person enters a percent. The core keeps the exact annual fraction. (`Sources/VeyrandiApplication/Capital/NativeDebtPreparation.swift`)

### VeyrandiApplication: Net worth

- The inclusion choice changes only the net worth count. Records, cost and cash stay as entered. (`Sources/VeyrandiApplication/Capital/NativeHoldingInclusionPreparation.swift`)
- Archiving a noncash position stops its net worth count from the date. Its valuations stay. (`Sources/VeyrandiApplication/Capital/NativeNoncashArchivePreparation.swift`)

### VeyrandiApplication: Noncash valuations

- A correction keeps the date of the valuation it replaces. The original stays in history. (`Sources/VeyrandiApplication/Capital/NativeNoncashPreparation.swift`)
- A new value adds a valuation. The earlier valuations stay as entered. (`Sources/VeyrandiApplication/Capital/NativeNoncashPreparation.swift`)
- A correction names the current record of its date and keeps that date. It states another value later. (`Sources/VeyrandiApplication/Capital/NativeNoncashPreparation.swift`)

### VeyrandiApplication: Portfolio review

- An adjustment estimate exists only when every price is known, the total is positive, and the targets total 100 percent. (`Sources/VeyrandiApplication/Capital/NativePortfolioReview.swift`)
- NativePortfolioTargetsPreparation saves all changed targets as one command, so a retry cannot apply a part of them. (`Sources/VeyrandiApplication/Capital/NativePortfolioReview.swift`)

### VeyrandiCore: Calculation

- Capture covers every debt input that changes a result, so two evaluations with different values never share inputs. (`Sources/VeyrandiCore/Domain/Capital/DebtInputCapture.swift`)
- Movements decide the actual caps, so they are captured as extra fields of their component record. (`Sources/VeyrandiCore/Domain/Capital/DebtInputCapture.swift`)

### VeyrandiCore: Capital

- Dates carry no time of day. Actions see the start-of-day quantity. Increases apply before decreases, so a same-day buy and sell never oversells. The record ID only breaks ties. (`Sources/VeyrandiCore/Domain/Capital/AssetHoldingState.swift`)
- The target asset of a conversion has no definition in the input, so its quantities are not checked. (`Sources/VeyrandiCore/Domain/Capital/AssetHoldingState.swift`)
- Only the average policy has a basis per unit. Lot policies need lot data that a holding lacks. (`Sources/VeyrandiCore/Domain/Capital/AssetHoldingState.swift`)
- When nothing remains, no basis remains. A supplied cost must equal the basis it removes. (`Sources/VeyrandiCore/Domain/Capital/AssetHoldingState.swift`)
- A position distribution is the cash the owner received. Ownership does not scale it. (`Sources/VeyrandiCore/Domain/Capital/AssetLots.swift`)
- Actions that change the held quantity do not commute, so two of them on one date have no defined order. (`Sources/VeyrandiCore/Domain/Capital/AssetLots.swift`)
- Every supplied cost and treatment must belong to an effective record of the right kind. A mis-keyed value would otherwise drop silently and the holding would report a wrong basis. (`Sources/VeyrandiCore/Domain/Capital/AssetPositionSideInputs.swift`)
- The captured records include every supplied cost and treatment, so a change of a side value changes the captured evidence. (`Sources/VeyrandiCore/Domain/Capital/AssetPositionSideInputs.swift`)
- Accrual includes the start date and excludes the end date. actual365 is ACT/365 Fixed. (`Sources/VeyrandiCore/Domain/Capital/CapitalArithmetic.swift`)
- An acquisition or disposal that states a cash event needs that event in the input, dated like the movement. Principal cash moves out for an acquisition and in for a disposal. A transfer has no cash. (`Sources/VeyrandiCore/Domain/Capital/CapitalCashLink.swift`)
- A holding and a cost history of one position at one date must report the same quantity. (`Sources/VeyrandiCore/Domain/Capital/CapitalCashLink.swift`)
- A known holding basis must equal the cost of the lots that the history still holds. An unknown basis or a lot of unknown cost is a gap of its own and is not compared. (`Sources/VeyrandiCore/Domain/Capital/CapitalCashLink.swift`)
- addedLot records the lot that an adjustment adds, so a later disposal can name it. The lot does not open by itself. (`Sources/VeyrandiCore/Domain/Capital/CorporateLotAdjustment.swift`)
- A reviewed lot cannot be acquired after the action. A reused lot keeps its acquisition date. (`Sources/VeyrandiCore/Domain/Capital/CorporateLotAdjustment.swift`)
- initialAsset is the asset of the lots when they were acquired. Every effective action up to the cutoff must belong to the asset that the chain has reached on its date. (`Sources/VeyrandiCore/Domain/Capital/CostBasisHistoryModels.swift`)
- A lot that a correction adds enters the inventory through its reviewed adjustment, not as an opening lot. (`Sources/VeyrandiCore/Domain/Capital/CostBasisHistoryState.swift`)
- Effective lots, effective trades, and the position cost must state one currency, whatever their order. (`Sources/VeyrandiCore/Domain/Capital/CostBasisHistoryState.swift`)
- Grouping keeps the stored order of the trades, which is the order of their acceptance. (`Sources/VeyrandiCore/Domain/Capital/CostBasisHistoryState.swift`)
- At the anchor the known lot costs must equal the position cost, or stay within it when a lot cost is unknown. (`Sources/VeyrandiCore/Domain/Capital/CostBasisHistoryState.swift`)
- On one date buys come before sells, so a sell may draw from a same-day buy. Trades of one side apply by creation time, then stored order, because acceptance allocates a sell against what earlier sells left. No record ID decides the order. (`Sources/VeyrandiCore/Domain/Capital/CostBasisHistoryState.swift`)
- The running inventory keeps open lots only. A closed lot never takes part in a later disposal. The calculation context already captures every input record, so the inventory carries no inputs. (`Sources/VeyrandiCore/Domain/Capital/CostBasisHistoryState.swift`)
- Without a held quantity there is nothing to convert. The conversion still moves the asset chain, which validation follows. (`Sources/VeyrandiCore/Domain/Capital/CostBasisHistoryState.swift`)
- An adjustment with a reviewed lot selection applies even to an empty inventory, so the review decides whether the quantity may change. An unreviewed one has nothing to adjust before any lot exists. (`Sources/VeyrandiCore/Domain/Capital/CostBasisHistoryState.swift`)
- The index keeps the first record for a duplicate ID, as a linear search would. (`Sources/VeyrandiCore/Domain/Capital/CostBasisHistoryValidation.swift`)
- Effective actions up to the cutoff follow the conversion chain from the initial asset in date order. An action of any other asset fails. Quantity-changing actions do not commute, so one position has at most one of them per date. (`Sources/VeyrandiCore/Domain/Capital/CostBasisHistoryValidation.swift`)
- Links and scope are checked for every record. Lifecycle and date rules apply only up to the cutoff, so a later incomplete record does not fail an earlier calculation. (`Sources/VeyrandiCore/Domain/Capital/CostBasisHistoryValidation.swift`)
- A lot that the disposal does not touch keeps its quantity. Only the average policy revalues it. (`Sources/VeyrandiCore/Domain/Capital/CostDisposalState.swift`)
- The average policy values every lot at the average cost. When an unknown cost leaves the average undefined, an untouched lot keeps its own cost. (`Sources/VeyrandiCore/Domain/Capital/CostDisposalState.swift`)
- After a conversion the holding is of the target asset, so the quotes of that asset price it. (`Sources/VeyrandiCore/Domain/Capital/InvestmentEvaluation.swift`)
- A retained observation does not grant implicit selection. A zero owned quantity still values to zero. (`Sources/VeyrandiCore/Domain/Capital/InvestmentEvaluation.swift`)
- A manual price older than manualFreshnessDays still values the holding and is marked stale, as a noncash valuation is. (`Sources/VeyrandiCore/Domain/Capital/InvestmentLedgerModels.swift`)
- Only a manual price goes stale on the freshness limit. A provider price has its own limit. (`Sources/VeyrandiCore/Domain/Capital/InvestmentLedgerModels.swift`)
- openingLot is the first effective lot that no trade acquired. Without an effective one it is the first such lot, which is the opening lot that a correction to zero removed. (`Sources/VeyrandiCore/Domain/Capital/InvestmentLedgerModels.swift`)
- chainActions follows the actions of the asset up to its conversion, then those of each target asset from after the conversion to its next conversion (A to B, B to C, or back to A). An action of one date belongs to the asset held at the start of that date. A target that assets does not hold ends the chain. (`Sources/VeyrandiCore/Domain/Capital/InvestmentLedgerModels.swift`)
- A holding ignores target actions from before the conversion for quantity. A valuation needs them: a quote of the target from before its split cannot price the holding. (`Sources/VeyrandiCore/Domain/Capital/InvestmentLedgerModels.swift`)
- pricedAsset gives the target asset after a conversion. A target that assets does not hold leaves source, whose quotes cannot price the new asset. (`Sources/VeyrandiCore/Domain/Capital/InvestmentLedgerModels.swift`)
- A sale stores its removed cost with its asset movement. Under the average policy the cost depends on every earlier record, so an inserted trade or a reversal changes it. One replay of the cost history recomputes every effective sale, so holding basis and cost history stay equal. (`Sources/VeyrandiCore/Domain/Capital/InvestmentMovementCosts.swift`)
- A sale from a lot of unknown cost has no cost, as at its acceptance. (`Sources/VeyrandiCore/Domain/Capital/InvestmentMovementCosts.swift`)
- The lot rows of an accepted sale are fixed. A trade or reversal that would give a later sale other lots cannot be accepted. It fails with blocked instead of the replay error. (`Sources/VeyrandiCore/Domain/Capital/InvestmentMovementCosts.swift`)
- A lot that a reversed correction added stays in history without a financial effect. (`Sources/VeyrandiCore/Domain/Capital/InvestmentOpeningProjection.swift`)
- Reversed trades and corporate actions stay as removed history, so only effective records block an opening change. A lot that a reversed correction added is removed history too. (`Sources/VeyrandiCore/Domain/Capital/InvestmentOpeningValidation.swift`)
- The new trade can lie before an accepted sale, so the cost of every sale comes from one replay. (`Sources/VeyrandiCore/Domain/Capital/InvestmentTradeProjection.swift`)
- A valuation older than freshnessDays stays in the total and is marked stale. (`Sources/VeyrandiCore/Domain/Capital/NoncashPosition.swift`)
- A noncash position has no account. Every dated manual valuation stays, so a new value never replaces an earlier one, and no valuation moves cash. (`Sources/VeyrandiCore/Domain/Capital/NoncashPosition.swift`)
- valuation(asOf:) returns the latest valuation on or before the day. A later record of one date replaces an earlier one of that date. (`Sources/VeyrandiCore/Domain/Capital/NoncashPosition.swift`)
- A valuation is retained history. A command may add valuations but may not change or remove one. (`Sources/VeyrandiCore/Domain/Capital/NoncashPosition.swift`)

### VeyrandiCore: Capital snapshots

- A snapshot never changes. Later records can make it differ from a current calculation, and the difference shows as stale. (`Sources/VeyrandiCore/Domain/Capital/CapitalSnapshot.swift`)
- An unavailable figure stays unavailable. No value is inferred. (`Sources/VeyrandiCore/Domain/Capital/CapitalSnapshot.swift`)
- A snapshot is saved once and never changes. A month end has one automatic snapshot. (`Sources/VeyrandiCore/Domain/Capital/CapitalSnapshot.swift`)

### VeyrandiCore: Debt

- A fee earns no interest, so it joins the balance at the first boundary on or after its date. (`Sources/VeyrandiCore/Domain/Capital/DebtCalculationState.swift`)
- A portion paid above what was owed is credit. The owed amount never goes negative. (`Sources/VeyrandiCore/Domain/Capital/DebtCalculationState.swift`)
- A trashed settlement has no financial effect, so its date and currency are not checked. (`Sources/VeyrandiCore/Domain/Capital/DebtCalculationValidation.swift`)
- A balanced debtPrincipal component (net zero) is limited to its linked side: the movements at linkedAccount, or without one the movements with the sign of the debt repayment. (`Sources/VeyrandiCore/Domain/Capital/DebtCalculationValidation.swift`)
- Fees earn no interest, so a charge never splits an accrual segment. (`Sources/VeyrandiCore/Domain/Capital/DebtEngine.swift`)
- The index makes a settlement part cost a lookup instead of a scan. When an identity repeats, the first event wins, as a linear search would. (`Sources/VeyrandiCore/Domain/Capital/DebtEventIndex.swift`)
- A debt owns the revision of its effective terms and dated settlements. Accepted actuals are always read from the ledger, never copied into this aggregate. (`Sources/VeyrandiCore/Domain/Capital/DebtLedgerModels.swift`)
- Later records replay on top of the last effective settlement date. A change on or before it needs the settlement reversed first. (`Sources/VeyrandiCore/Domain/Capital/DebtLedgerModels.swift`)
- Planned repayment terms drive the timeline and payoff scenarios. They never change an accepted balance. (`Sources/VeyrandiCore/Domain/Capital/DebtRepaymentTerms.swift`)
- openEnd is 9999-12-31 for a term with no planned end. The next dated term closes it. (`Sources/VeyrandiCore/Domain/Capital/DebtRepaymentTerms.swift`)

### VeyrandiCore: Debt payoff

- A loan that cannot be simulated, or a fee or budget outside the request, must fail instead of dropping out. (`Sources/VeyrandiCore/Domain/Capital/DebtPayoffEngine.swift`)
- A pause keeps accruing by decision. paymentShortfall lists debts that grew on a payment date outside their pause. (`Sources/VeyrandiCore/Domain/Capital/DebtPayoffModels.swift`)
- Interest accrues over the open segment of each loan, not date by date. A non-additive day count such as 30/360 then gives the same interest whatever zero-effect dates lie inside the segment. (`Sources/VeyrandiCore/Domain/Capital/DebtPayoffOperations.swift`)
- A payment or an accepted settlement changes the principal, so it ends the segment of its loan. (`Sources/VeyrandiCore/Domain/Capital/DebtPayoffOperations.swift`)
- The budget covers the accepted payments of the date too. They leave nothing below zero. (`Sources/VeyrandiCore/Domain/Capital/DebtPayoffState.swift`)
- Fees are outside the comparison and an accepted reduction is added back. Only interest that proposed payments left unpaid can raise principal plus interest above the previous request date. (`Sources/VeyrandiCore/Domain/Capital/DebtPayoffState.swift`)
- A payment posts interest in whole minor units, so the minimum is capped by the posted total. (`Sources/VeyrandiCore/Domain/Capital/DebtPayoffState.swift`)
- Interest that posts as zero on a loan with nothing else owed is still paid, so that it is posted. (`Sources/VeyrandiCore/Domain/Capital/DebtPayoffState.swift`)
- Accrual continues during a pause. Only the planned payments stop. (`Sources/VeyrandiCore/Domain/Capital/DebtRepaymentTerms.swift`)
- A retained payoff is separate from actual repayments. A digest of its source inputs shows when those inputs changed after the save. (`Sources/VeyrandiCore/Domain/Capital/DebtRepaymentTerms.swift`)

### VeyrandiCore: Debt settlements

- A waiver is a noncash reduction. It creates no ledger event and moves no cash. (`Sources/VeyrandiCore/Domain/Capital/ReviewedDebtSettlementChange.swift`)
- A reversal removes one effective settlement. When the settlement is a payment, its cash event moves to Trash. (`Sources/VeyrandiCore/Domain/Capital/ReviewedDebtSettlementChange.swift`)
- A waiver dated before a later settlement is rejected. It would turn that settlement into overpayment credit without a review. (`Sources/VeyrandiCore/Domain/Capital/ReviewedDebtSettlementChange.swift`)

### VeyrandiCore: Investments

- A split ratio must be a finite decimal. An endless ratio must be entered as a quantity correction. (`Sources/VeyrandiCore/Domain/Capital/ReviewedInvestmentAction.swift`)
- A quantity correction states a quantity at its date. No later trade may depend on the old quantity. (`Sources/VeyrandiCore/Domain/Capital/ReviewedInvestmentAction.swift`)
- A correction down removes quantity from the oldest lots first. Each lot keeps its exact cost per unit. (`Sources/VeyrandiCore/Domain/Capital/ReviewedInvestmentAction.swift`)
- A corporate action reaches a position only after the opening day of that position. (`Sources/VeyrandiCore/Domain/Capital/ReviewedInvestmentActionReversal.swift`)
- Without the trade, a later sale can have another average cost. The code replays every sale cost. (`Sources/VeyrandiCore/Domain/Capital/ReviewedInvestmentReversal.swift`)
- A bought lot that a later effective disposal uses blocks the reversal of its trade. (`Sources/VeyrandiCore/Domain/Capital/ReviewedInvestmentReversal.swift`)
- A movement cost is a side input of an effective movement only. Removed movements drop their costs. (`Sources/VeyrandiCore/Domain/Capital/ReviewedInvestmentReversal.swift`)
- A price from before a split is the price of an old unit. It cannot value the new quantity. (`Sources/VeyrandiCore/Domain/Capital/ValuationEngine.swift`)

### VeyrandiCore: Money rounding

- A payment posts accrued interest in whole minor units (half-even), as a lender ledger does. Dates without a payment never round, so sub-minor interest carries and exact denominators stop growing. (`Sources/VeyrandiCore/Domain/Capital/DebtPayoffOperations.swift`)
- The total converts once to the target currency at minor-unit precision (half-even). The rounded total splits by largest remainder of the exact portion conversions. Equal remainders go to principal, interest, then fees. (`Sources/VeyrandiCore/Domain/Capital/DebtPortionAllocation.swift`)
- total rounds once from the exact payment, so it can differ from the sum of the rounded portions. (`Sources/VeyrandiCore/Domain/Capital/DebtRepaymentTerms.swift`)
- The supplied rate is effective per payment period. It is not an inferred annual APR. (`Sources/VeyrandiCore/Domain/Capital/InstallmentAmortization.swift`)
- A payment below half a minor unit would give lines that pay nothing, so it is rejected. (`Sources/VeyrandiCore/Domain/Capital/InstallmentAmortization.swift`)
- annuityPowerScale keeps 60 fraction digits in each product of the power (1 + i)^n. (`Sources/VeyrandiCore/Domain/Capital/InstallmentAmortization.swift`)
- maximumRateScale limits a period rate to 12 fraction digits. It bounds the amplification of the power rounding. (`Sources/VeyrandiCore/Domain/Capital/InstallmentAmortization.swift`)
- annuity holds (1 + i)^n as a 60-digit fixed-point integer. Each rounding adds at most 5e-61 relative error, and about 24 products round for 4096 periods. The denominator is at least 1e-12 for a rate with at most 12 decimals. The payment error stays below 1e-40, far under the minor unit that rounds it. (`Sources/VeyrandiCore/Domain/Capital/InstallmentAmortization.swift`)
- fixedProduct rounds half up to the scale. (`Sources/VeyrandiCore/Domain/Capital/InstallmentAmortization.swift`)

### VeyrandiCore: Reviewed commands

- DebtSettlementChangeProjection applies the same command that the save keeps. The preview therefore shows what the save stores. (`Sources/VeyrandiCore/Domain/Capital/ReviewedDebtSettlementChange.swift`)
- A debt settlement change must be the only operation of its command. The command keeps the reviewed reason in its detailed history. (`Sources/VeyrandiCore/Domain/Capital/ReviewedDebtSettlementChange.swift`)
- The evaluation adds the action to a copy of the accepted book. The preview therefore reads what the save keeps. (`Sources/VeyrandiCore/Domain/Capital/ReviewedInvestmentAction.swift`)
- The reversal applies to a copy of the accepted book. The preview reads exactly what the command keeps. (`Sources/VeyrandiCore/Domain/Capital/ReviewedInvestmentActionReversal.swift`)
- An action reversal creates the trash group of its command and must be alone in it. The command keeps the reviewed reason. (`Sources/VeyrandiCore/Domain/Capital/ReviewedInvestmentActionReversal.swift`)
- The reversal applies to a copy of the accepted book. The preview reads exactly what the command keeps. (`Sources/VeyrandiCore/Domain/Capital/ReviewedInvestmentReversal.swift`)
- A trade reversal creates the trash group of its command and must be alone in it. The command keeps the reviewed reason. (`Sources/VeyrandiCore/Domain/Capital/ReviewedInvestmentReversal.swift`)

### VeyrandiUI: Accessibility

- The net worth figure reads the amount in words, as the net worth history does. (`Sources/VeyrandiUI/Capital/NativeCapitalLead.swift`)

### VeyrandiUI: Accessibility identifiers

- An identifier on a Section replaces the row and button identifiers, so the identifier goes on the header only. (`Sources/VeyrandiUI/Capital/NativeInvestmentTradeHistory.swift`)

### VeyrandiUI: Calendar

- The query counts weekdays from 1 for Monday. Calendar counts from Sunday, so the code converts. (`Sources/VeyrandiUI/Capital/NativePortfolioReviewPage.swift`)

### VeyrandiUI: Capital

- A holding that opens after the cutoff has no value yet, and no rate can give it one. (`Sources/VeyrandiUI/Capital/NativeCapitalLead.swift`)
- The inclusion choice counts a holding position in net worth or leaves it out. Records, cost, and cash stay as entered. (`Sources/VeyrandiUI/Capital/NativeHoldingInclusionToggle.swift`)
- Archiving a noncash position stops net worth from counting it from the chosen date. Its valuations stay. (`Sources/VeyrandiUI/Capital/NativeNoncashArchiveSection.swift`)
- The current valuation is the newest by date, as Core defines it. It is not the last one in the list. (`Sources/VeyrandiUI/Capital/NativeNoncashDetail.swift`)
- A new noncash position always states a value. An edit of an existing one may leave every valuation as it is. (`Sources/VeyrandiUI/Capital/NativeNoncashForm.swift`)

### VeyrandiUI: Capital growth

- The growth view is an estimate from the person assumptions. It changes no records. (`Sources/VeyrandiUI/Capital/NativeCapitalGrowthView.swift`)

### VeyrandiUI: Capital snapshots

- Opening Capital saves every month end that is due, so none is lost while the app is closed. A new saveRequest saves a snapshot of today. The modifier goes on the list, which is always on screen, because an empty block would not run a task. (`Sources/VeyrandiUI/Capital/NativeCapitalSnapshots.swift`)
- The day is part of the task key. A new day with no new record can make a month end due. (`Sources/VeyrandiUI/Capital/NativeCapitalSnapshots.swift`)
- A second save request while the first save runs does nothing. It is not a failed save. (`Sources/VeyrandiUI/Capital/NativeCapitalSnapshots.swift`)
- The figures and the basis come from one read. A snapshot of an older read is not saved as the new one. (`Sources/VeyrandiUI/Capital/NativeCapitalSnapshots.swift`)

### VeyrandiUI: Debts

- A dated fee or rate change is noncash and leaves account balances unchanged. (`Sources/VeyrandiUI/Capital/NativeDebtAdjustmentForm.swift`)
- The schedule runs once per accepted read and day, not once per render. (`Sources/VeyrandiUI/Capital/NativeDebtDetail.swift`)
- The stored debt can change while the form is open. A review of the earlier debt always conflicts. (`Sources/VeyrandiUI/Capital/NativeDebtForm.swift`)
- A repayment scenario covers the open owed debts of the budget currency. Saving it creates no payment. (`Sources/VeyrandiUI/Capital/NativeDebtPayoffForm.swift`)
- A retry reuses the same retained operation of the prepared command. (`Sources/VeyrandiUI/Capital/NativeDebtReviewSheet.swift`)
- The sheet owns the reviewed value, so its facts and its save always come from one preparation. (`Sources/VeyrandiUI/Capital/NativeDebtReviewSheet.swift`)
- A waiver creates no cash movement. A reversal shows the account read after its event moves to Trash. (`Sources/VeyrandiUI/Capital/NativeDebtSettlementChangeForm.swift`)

### VeyrandiUI: Dynamic Type

- A pinned failure covers about half the screen at accessibility sizes. There it scrolls with the Form, above the facts it asks to review. (`Sources/VeyrandiUI/Capital/NativeInvestmentMetadataForm.swift`)
- A pinned failure footer covers about half the screen at accessibility sizes. There it scrolls with the Form, above the original facts it asks to review. (`Sources/VeyrandiUI/Capital/NativeInvestmentOpeningForm.swift`)
- A pinned failure covers about half the screen at accessibility sizes. There it scrolls with the Form, above the facts it asks to review. (`Sources/VeyrandiUI/Capital/NativeInvestmentTradeForm.swift`)

### VeyrandiUI: Hidden mode

- The net worth figure says Amounts are hidden instead of the symbol and the dots. (`Sources/VeyrandiUI/Capital/NativeCapitalLead.swift`)
- A zero figure is a default and prints no row. Hidden mode keeps the rows, so a row reveals no amount. (`Sources/VeyrandiUI/Capital/NativeDebtDetail.swift`)
- The money field stays empty in hidden mode until the person types in it. (`Sources/VeyrandiUI/Capital/NativeDebtReviewSheet.swift`)
- Hidden amounts stay out of the term fields until the person types them. (`Sources/VeyrandiUI/Capital/NativeDebtTermFields.swift`)
- The label never discloses the freeform provider identity of a price source while amounts are hidden. (`Sources/VeyrandiUI/Capital/NativeInvestmentPriceOriginLabel.swift`)
- Hidden mode keeps the trade date and hides the side, as the trade review does. (`Sources/VeyrandiUI/Capital/NativeInvestmentTradeHistory.swift`)
- The targets form shows the names and the target shares, so hidden mode removes it. (`Sources/VeyrandiUI/Capital/NativePortfolioReviewPage.swift`)

### VeyrandiUI: IPad layout

- On iPad a page-sized sheet keeps every row readable at large text sizes. (`Sources/VeyrandiUI/Capital/NativeInvestmentActionForm.swift`)
- On iPad a page-sized sheet keeps every row readable at large text sizes. (`Sources/VeyrandiUI/Capital/NativeNoncashForm.swift`)

### VeyrandiUI: Investments

- A retry of a corporate action review reuses the identity of that review. (`Sources/VeyrandiUI/Capital/NativeInvestmentActionForm.swift`)
- The discarded review had an operation ID, so another attempt takes a fresh identity on the current read. (`Sources/VeyrandiUI/Capital/NativeInvestmentActionForm.swift`)
- Trade cash of a linked holding must use the linked position account. (`Sources/VeyrandiUI/Capital/NativeInvestmentLinkFields.swift`)
- Price submission keeps the original price observation clock. Dispatch uses its actual acceptance time. (`Sources/VeyrandiUI/Capital/NativeInvestmentPriceSubmission.swift`)
- A retry of a reversal reuses the operation ID of the retained review. (`Sources/VeyrandiUI/Capital/NativeInvestmentReversalForm.swift`)
- A later trade already uses these units, so no retry of this review can pass. (`Sources/VeyrandiUI/Capital/NativeInvestmentTradeForm.swift`)

### VeyrandiUI: Numerical input

- A percent keeps four fraction digits. An amount keeps the minor units of its currency. (`Sources/VeyrandiUI/Capital/NativeCapitalGrowthView.swift`)
- The strict parser reads only groups of three, so the formatter writes no group separator. (`Sources/VeyrandiUI/Capital/NativeDebtForm.swift`)
- The strict parser reads only groups of three, so the formatter writes no group separator. (`Sources/VeyrandiUI/Capital/NativeInvestmentOpeningForm.swift`)
- The strict parser reads only groups of three, so the formatter writes no group separator. (`Sources/VeyrandiUI/Capital/NativeInvestmentPriceForm.swift`)

### VeyrandiUI: Platform bug

- The currency picker is a pushed list and not a menu. On iPad a menu opens in its own window, and opening it while the keyboard changes ends the app inside UIKit. (`Sources/VeyrandiUI/Capital/NativeNoncashForm.swift`)

### VeyrandiUI: Portfolio

- Adjustment figures are estimates. The page moves no cash and places no trade. (`Sources/VeyrandiUI/Capital/NativePortfolioReviewPage.swift`)
- NativePortfolioTargetsForm edits all targets in one command. An empty field means no target for that asset. (`Sources/VeyrandiUI/Capital/NativePortfolioReviewPage.swift`)

### VeyrandiUI: Reviewed commands

- A review of an older read cannot save. After the ledger confirms that it did not apply, the fields come back with the input so the person can review again. (`Sources/VeyrandiUI/Capital/NativeNoncashForm.swift`)
- A review of an older read cannot save. After the ledger confirms that it did not apply, the fields come back with the input so the person can review again. (`Sources/VeyrandiUI/Capital/NativePortfolioReviewPage.swift`)

### VeyrandiUI: SwiftUI layout

- AnyLayout keeps the same native field responder when the row changes direction. (`Sources/VeyrandiUI/Capital/NativeInvestmentForm.swift`)

### VeyrandiUI: Time zones

- A valuation synced from a time zone ahead can be dated after today here, so the date range ends at the last valuation date. (`Sources/VeyrandiUI/Capital/NativeNoncashArchiveSection.swift`)
