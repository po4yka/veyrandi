# 0038. Decisions in Plans

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiApplication: Money rounding

- Plan figures sum the exact lines and round the sum once, as the option comparison does. (`Sources/VeyrandiApplication/Plans/NativePlanAnalysis.swift`)

### VeyrandiApplication: Plan search

- Search folds text with NFKC and lowercases it in the locale. Full-width and composed forms match, and accents stay distinct. (`Sources/VeyrandiApplication/Plans/NativePlanDiscovery.swift`)

### VeyrandiApplication: Plans

- A known amount stays visible when some part of the estimate is unknown. (`Sources/VeyrandiApplication/Plans/NativePlanAnalysis.swift`)
- A link or funding use that Core leaves out stays as a gap and is shown (owner decision 1). (`Sources/VeyrandiApplication/Plans/NativePlanAnalysis.swift`)
- stillToPay is the target minus paid, floored at zero. It is nil while no price is known or a payment is inactive. (`Sources/VeyrandiApplication/Plans/NativePlanAnalysis.swift`)
- assigned never exceeds what is still to pay. (`Sources/VeyrandiApplication/Plans/NativePlanAnalysis.swift`)
- Extra held money stays reserved until the person releases it. (`Sources/VeyrandiApplication/Plans/NativePlanAnalysis.swift`)
- Outstanding funding converts at the selected rates. Uses of removed or corrected records do not count as consumption. (`Sources/VeyrandiApplication/Plans/NativePlanAnalysis.swift`)
- A changed estimate appends one revision. The first revision keeps the earlier estimate as its base. Ledger, links and payments are not touched. (`Sources/VeyrandiApplication/Plans/NativePlanEstimate.swift`)
- A nil price is unknown, never zero. (`Sources/VeyrandiApplication/Plans/NativePlanEstimate.swift`)
- A plan link states a share. The record stays the only owner of the money. (`Sources/VeyrandiApplication/Plans/NativePlanFunding.swift`)
- The share is of the expense that the candidate list shows, also when a fee comes first. (`Sources/VeyrandiApplication/Plans/NativePlanFunding.swift`)
- A deposit outcome names the same deposit stage, and the exposure must keep fitting what was paid. (`Sources/VeyrandiApplication/Plans/NativePlanFunding.swift`)
- A hold or cancel changes intentions, never payments, funding or links. (`Sources/VeyrandiApplication/Plans/NativePlanLifecycle.swift`)
- A completed or cancelled plan can only be reopened, as a draft or an active plan. (`Sources/VeyrandiApplication/Plans/NativePlanLifecycle.swift`)
- A closed plan is reopened first. A second completion would add a second history entry. (`Sources/VeyrandiApplication/Plans/NativePlanLifecycle.swift`)
- Core counts a stage through a required cost. A plan with only optional costs has none, so stages that are not deposits are checked here. (`Sources/VeyrandiApplication/Plans/NativePlanLifecycle.swift`)
- A link to a record without financial effect pays nothing. Core reports it as inactive coverage. (`Sources/VeyrandiApplication/Plans/NativePlanLifecycle.swift`)
- A return or a retained deposit is not a payment, so it is not a Core payment link. (`Sources/VeyrandiApplication/Plans/NativePlanProjection.swift`)
- The record and the plan live in two stores. A retry after a partial save must not consume held money twice or add a second link. Save the plan before the command, so a stop before the link leaves no consumed money without a link. (`Sources/VeyrandiApplication/Plans/NativePlanRecordPayment.swift`)
- A link stays when the ledger already consumed held money for the record. That use has no undo here, and without the link the money has no owner. (`Sources/VeyrandiApplication/Plans/NativePlanRecordPayment.swift`)
- A scenario result is an estimate from stated inputs. It does not say that a purchase is safe. (`Sources/VeyrandiApplication/Plans/NativePlanScenarioRun.swift`)
- The floor is entered in the reporting currency of that day. After a change of that currency, rates convert it. A floor of zero needs no rate. (`Sources/VeyrandiApplication/Plans/NativePlanScenarioRun.swift`)
- A plan with no stage has no schedule, so its amount still to pay is one payment on its target date. (`Sources/VeyrandiApplication/Plans/NativePlanScenarioRun.swift`)
- A subscription payment appears once, from its own schedule. An unknown price leaves the path incomplete. (`Sources/VeyrandiApplication/Plans/NativePlanScenarioRun.swift`)
- A nil cost price keeps the cost visible with an unknown amount. It is never read as zero. (`Sources/VeyrandiApplication/PlanValues/NativePlanStructure.swift`)
- A refundable stage is a deposit. It counts as cash needed, not as spending. (`Sources/VeyrandiApplication/PlanValues/NativePlanStructure.swift`)
- Booked never means paid. (`Sources/VeyrandiApplication/PlanValues/NativePlanStructure.swift`)
- The record owns the money. A plan link states only the share of it. (`Sources/VeyrandiApplication/PlanValues/NativePlanStructure.swift`)

### VeyrandiUI: Accessibility

- A LabeledContent with no content removes the button from the accessibility tree. Keep content in the row that holds the button. (`Sources/VeyrandiUI/Plans/NativePlanOptionSections.swift`)

### VeyrandiUI: Hidden amounts

- Hidden amounts leave the amount of the entry form seed empty. (`Sources/VeyrandiUI/EntryState/NativePlanEntry.swift`)
- Hidden amounts leave the amount of the purchase entry seed empty. (`Sources/VeyrandiUI/EntryState/NativePlanEntry.swift`)

### VeyrandiUI: Money input

- An editable amount has no group separator. The strict parser must read the text back. (`Sources/VeyrandiUI/PlanFields/NativePlanText.swift`)

### VeyrandiUI: Plan commands

- NativePlanFundingSubmission holds one reviewed command. A retry sends the same command, so an unknown outcome cannot apply it twice. (`Sources/VeyrandiUI/Plans/NativePlanFundingSheets.swift`)
- reviewAgain clears a held command only when the ledger confirms that it did not apply. This stops a second application of the same command. (`Sources/VeyrandiUI/Plans/NativePlanFundingSheets.swift`)
- pendingLink holds a consumed-funding command that already applied. A retry then saves only the link and does not consume the funding again. (`Sources/VeyrandiUI/Plans/NativePlanFundingSheets.swift`)

### VeyrandiUI: Plan editing

- An option that another window removed stays removed. An edit must not add it again as a new option. (`Sources/VeyrandiUI/Plans/NativePlanOptionForm.swift`)

### VeyrandiUI: Plan scenarios

- The balance path of a scenario is an estimate from the inputs. It is not a statement that a purchase is safe. (`Sources/VeyrandiUI/Plans/NativePlanScenarioSections.swift`)

### VeyrandiUI: Plan stages

- A stage that has payments cannot be removed. (`Sources/VeyrandiUI/Plans/NativePlanStageForm.swift`)
- Live notes never block a save. A stage total above or below the estimate only informs. (`Sources/VeyrandiUI/Plans/NativePlanStructureSections.swift`)

### VeyrandiUI: Plans

- An empty price on a plan cost is a known cost with an unknown price. (`Sources/VeyrandiUI/Plans/NativePlanEditors.swift`)
- A draft that still waits for this stage comes first. A second record would pay the stage twice. (`Sources/VeyrandiUI/EntryState/NativePlanEntry.swift`)
- startFilled links nothing. The saved record gets a match card on its page, and the person confirms the link there. (`Sources/VeyrandiUI/EntryState/NativePlanEntry.swift`)
- finishPlanLink keeps the draft recoverable until the plan link is durable. A retry changes nothing that already saved. (`Sources/VeyrandiUI/EntryState/NativePlanEntry.swift`)
- A plan link that saved before its funding use failed is removed together with that use when the person keeps the record without the plan. (`Sources/VeyrandiUI/EntryState/NativePlanEntry.swift`)
- The revision applies to the stored plan, so payments or links saved meanwhile stay. (`Sources/VeyrandiUI/Plans/NativePlanEstimateSheet.swift`)
- The current stored plan keeps links and payments that changed while the form was open. (`Sources/VeyrandiUI/Plans/NativePlanForm.swift`)

### VeyrandiUI: Sheet hosting

- The List of the page hosts the sheet and the alert. On a Section, a modifier applies to its header, rows, and footer, and the sheet closes itself. (`Sources/VeyrandiUI/Plans/NativePlanStructureSections.swift`)
