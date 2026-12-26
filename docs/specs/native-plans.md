---
paths:
  - Sources/VeyrandiUI/Plans/NativePlansPage.swift
  - Sources/VeyrandiUI/Plans/NativePlansPage+Path.swift
  - Sources/VeyrandiUI/Plans/NativePlanPath.swift
  - Sources/VeyrandiUI/Plans/NativePlanThread.swift
  - Sources/VeyrandiUI/Plans/NativePlanTemplates.swift
---
# native-plans Specification

## Purpose
Let a person start a plan from an empty page, and find and read each plan when there are some.

## Requirements

### Requirement: The page without plans shows the ways to start
When no plan is current, the Plans page SHALL show one card. The card SHALL have a dot with the text "No plans yet", or "No current plans" when each plan is archived or cancelled. One thread SHALL go from the dot to each action: New purchase, New planned expense, and Check a purchase. The form of a thread SHALL show the difference: a purchase has one end, a planned expense has more payments on its way, and a check has a loop and a dashed part before its end. The thread SHALL have the ink of the text, and only its end SHALL have the tint. On the card, the planned expense SHALL name two of its kinds: Relocation and Repair. Check a purchase SHALL show only when the book has purchase decisions. A book that the person cannot edit SHALL show no action that creates a plan. The threads SHALL be hidden from VoiceOver, because the action names state the same content.

#### Scenario: A book with no plans
- **WHEN** the person opens Plans in a book with no plan
- **THEN** the page shows "No plans yet" and the three actions
- Test: `NativePlansTests.testPlansViewsSearchFilterAndWishlistBought`

#### Scenario: Only an archived plan
- **WHEN** the only plan of the book is archived
- **THEN** the page shows "No current plans", New purchase, and New planned expense
- **AND** Filters stays available, so that the person can show the archived plan
- Test: `NativePlansTests.testPlanCancelReopenCompleteAndArchiveKeepTheirStateAcrossARelaunch`

#### Scenario: A book that the person can only view
- **WHEN** a Viewer opens Plans in a shared book with no plan
- **THEN** the page shows "No plans yet" and no action
- Test: `NativePlansTests.testAViewerSeesNoWayToStartAPlan`

### Requirement: No control without an effect
When the last plan of the book goes away, the page SHALL clear the view, the search, and the filters. The view control (All plans, Purchases, Expenses, Waiting) SHALL show only when a plan is in the list, a filter or a search is active, or another view than All plans is selected. Search, Filters, Check a purchase in the menu, and Show cancelled plans SHALL show only when the book has a plan. Templates SHALL show in the menu only when the book has a plan or a template.

#### Scenario: Controls of the empty page
- **WHEN** the book has no plan and no template
- **THEN** the page shows no view control, no search field, no Filters, and no More menu
- Test: `NativePlansTests.testPlansViewsSearchFilterAndWishlistBought`

### Requirement: The first plan continues its path
After the person saves a plan from the empty page and the form closes, the thread of the selected action SHALL become the mark of the new plan row, and the other threads SHALL go back to the dot. The page SHALL keep the empty card below the form until the form closes. The card SHALL first become the row, and only then SHALL the undo row, the summary, the view control, and the other actions show. VoiceOver SHALL then move to the new plan row. With Reduce Motion the plan row SHALL show at once, and the drawing SHALL fade to the mark with no movement. The opening of the page SHALL start no motion: the empty card SHALL show its full drawing at once. When a view, a search, or a filter with no result hides the saved plan, the page SHALL clear it, so that the saved plan is in the list.

#### Scenario: Save the first purchase
- **WHEN** the person selects New purchase on the empty page and saves "Road bike"
- **THEN** the page shows the row "Road bike" with the summary and the view control
- Test: `NativePlansTests.testPlansViewsSearchFilterAndWishlistBought`

#### Scenario: Save a plan that the search hides
- **WHEN** a search has no result and the person saves a new plan from that page
- **THEN** the search ends and the page shows the new plan with the other plans
- Test: `NativePlansTests.testASavedPlanShowsWhenASearchHidesEachPlan`

#### Scenario: Cancel the form
- **WHEN** the person closes the form with no save
- **THEN** the page shows the same empty card
- Test: `NativePlansTests.testPlanCancelAsksOnlyAfterAnEditAndPreservesTheDraft`

### Requirement: A plan row has a mark
Each plan row SHALL have a mark in the form of its action. The mark SHALL show the status and no progress: a draft has a dim dashed mark, a cancelled plan and a plan on hold have a dim mark, an active plan has a lit mark with an open end, and a completed plan and an active plan that is bought have a lit mark with a filled end. A purchase that waits for a decision SHALL have the form of a check, and its row SHALL state how long it waits in each view. The status text of the row SHALL state the same content. The mark SHALL scale with the text. At an accessibility text size the row SHALL have no mark.

#### Scenario: A new purchase
- **WHEN** the person saves a new purchase
- **THEN** its row shows the lit mark of a purchase with an open end and the text "Active"

### Requirement: An empty result names its way back
When a search or a filter has no result, the page SHALL show "No matching plans" and one thread that turns back to Clear filters. New purchase and New planned expense SHALL stay below it. When one view has no plan, the page SHALL show the text of that view and the action that adds a plan to it. The view control SHALL stay above it. The Waiting view SHALL offer Check a purchase.

#### Scenario: A filter with no result
- **WHEN** the person filters for Completed and no plan is completed
- **THEN** the page shows "No matching plans" and Clear filters
- **AND** Clear filters shows each plan again
- Test: `NativePlansTests.testPlansViewsSearchFilterAndWishlistBought`

### Requirement: The title stays whole during a search
While a search is open, the Plans page SHALL show its title small, between the Back button and the tools. The title SHALL stay whole while the list scrolls, at each text size. When no search is open, the page SHALL show its large title. When the search field goes away with the last plan, the search SHALL close.

#### Scenario: The list scrolls during a search
- **WHEN** the text size is the largest and the person scrolls the list of a search a short distance
- **THEN** the title is not cut and is not below the Back button
- **AND** the large title comes back when the search closes
- Test: `NativePlansTests.testLargestPlansTitleStaysWholeWhileASearchScrolls`

### Requirement: The first template comes from a plan
When the book has no template, the Templates sheet SHALL show "No templates yet" and each plan that is not archived below Save as template. A selected plan SHALL open the template name. A template row and a plan row of this sheet SHALL have the dashed form of the mark.

#### Scenario: Save a template from the empty sheet
- **WHEN** the person opens Templates with one plan "Road bike" and no template, selects the plan, and saves
- **THEN** the sheet lists the template "Road bike"
- Test: `NativePlansTests.testTheFirstTemplateComesFromAPlan`
