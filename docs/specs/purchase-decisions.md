---
paths:
  - Sources/VeyrandiUI/Purchases/NativePurchaseDecisionsPage.swift
  - Sources/VeyrandiUI/Purchases/NativeWaitingListSection.swift
  - Sources/VeyrandiUI/Purchases/NativeWaitThreads.swift
  - Sources/VeyrandiUI/Purchases/NativeWaitThreadsMark.swift
  - Sources/VeyrandiUI/Purchases/NativeDecidedSection.swift
  - Sources/VeyrandiUI/PurchaseValues/NativePurchaseText.swift
  - Sources/VeyrandiUI/Purchases/NativePurchaseCheckLines.swift
  - Sources/VeyrandiUI/Purchases/NativeWalletEnvelopeLine.swift
  - Sources/VeyrandiUI/Purchases/NativePurchaseCheckAnswer.swift
---
# purchase-decisions Specification

## Purpose

Show on one page the purchases that wait for a decision, the time that is left for each, the decisions of the last 30 days, and the money that was not spent.

## Requirements

### Requirement: Order of the page

The page SHALL show, from the top: the waiting list with the Check a purchase action, the Wallet payments to review, the purchases for the "Was it worth it?" question, the decided purchases, the spending rules, the challenges, and the links to Spending patterns and to Shortcuts and Wallet. The toolbar SHALL have the Add to waiting list action. A section of payments, questions, or decided purchases with no content SHALL NOT show. A failed save SHALL show its message as the first row. A failed load SHALL name the page and offer Retry, and a successful Retry SHALL also read the Wallet payments.

#### Scenario: Empty page

- **WHEN** a person has no wait, no payment to review, and no decision
- **THEN** the waiting list states that nothing is waiting and shows Check a purchase
- **AND** the page shows no "Was it worth it?" section and no Decided section

#### Scenario: Read-only book

- **WHEN** the person cannot write to the book
- **THEN** the toolbar shows no Add to waiting list action

### Requirement: Waiting purchases

The waiting list SHALL show each open wait one time, with the wait that ends first at the top. A row SHALL show the name, the price, and the count of days left, or Ready to decide after the end of the wait. A row SHALL open the decision of its wait. With hidden amounts, the currency symbol next to the hidden value SHALL stay in the place of the price, and VoiceOver SHALL say that amounts are hidden.

#### Scenario: A wait and a wait that ended

- **WHEN** a wait of 7 days started 4 days ago, and the wait of a second purchase ended yesterday
- **THEN** the second purchase is first and shows Ready to decide
- **AND** the first purchase shows 3 days left

#### Scenario: Hidden price

- **WHEN** amounts are hidden and a purchase of 80 EUR waits, in English
- **THEN** its row shows "€••••" in the place of the price
- **AND** VoiceOver says "Amounts are hidden" and gives no value

### Requirement: Threads of the waiting list

Above the rows, a thread mark SHALL show the time of the waits, as the "Threads and scenes" rule of `docs/design/spec/09-visual-system.md` states. Each open wait SHALL be one thread that goes to the vertical line of the decision, for the 7 waits that end first. The lit part SHALL show the share of the wait that passed, and dashes SHALL show the share that is left. Only an ended wait SHALL reach the line. A purchase that was bought SHALL continue after the line, and its thread SHALL rest with a gap after the line, so that it does not touch an ended wait. A purchase that was skipped SHALL turn at the line and go back. The mark SHALL keep the 7 latest decisions of the last 30 days. The row of each purchase SHALL show its own thread in the same form. In a right-to-left language the mark SHALL be mirrored. The mark SHALL show no amount and take no touch, and it SHALL be hidden from VoiceOver, because the rows give the same facts and actions. With no open wait and no recent decision, the page SHALL show no mark. At an accessibility text size, the page and its rows SHALL show no mark.

#### Scenario: Half of a wait

- **WHEN** 5 days of a 10-day wait passed
- **THEN** half of the thread is lit, and one more extension of 10 days makes the lit part one quarter

#### Scenario: Eight waits

- **WHEN** a person has 8 open waits
- **THEN** the mark shows the 7 waits that end first, and the rows show all 8

### Requirement: Motion of the threads

The mark SHALL move only for a change of the waits, and each change SHALL play one time, in the Lumen duration. When only the time changed, the mark SHALL show the new state with no motion after a sheet of the page closes or after the app becomes active again. While a sheet of the page is open, the mark SHALL keep its last state; it SHALL play the change after the sheet closes. A first view SHALL show the still mark. A decided thread SHALL go to the line in its own lane and then continue or turn back, so that it crosses no open thread before the line. A new wait, also the first one, SHALL come in from the leading edge. A longer wait SHALL make the lit part shorter. A reopened wait SHALL return by the same path, to its last lane or to the nearest free one. The other open threads SHALL keep their lanes. The motion SHALL NOT delay a save, a row, or a spoken value.

#### Scenario: Skip a purchase

- **WHEN** a person selects Skip in the decision of a wait and closes the sheet
- **THEN** its thread goes to the line, turns, and comes to rest below the open threads
- **AND** a "Not spent" figure that the page showed before rolls to its new value at the same time; the first figure shows at once

#### Scenario: Reopen a decision

- **WHEN** a person reopens a skipped wait
- **THEN** the thread returns to the open waits, the other open threads stay, and the "Not spent" figure loses its price

#### Scenario: Reduce Motion or Low Power Mode

- **WHEN** Reduce Motion or Low Power Mode is on and the state of a wait changes
- **THEN** the old thread fades out and the new thread fades in, with no movement
- **AND** the "Not spent" figure changes with no roll of its digits

### Requirement: Decided purchases

The Decided section SHALL show the purchases that were bought or skipped in the last 30 days, with the latest decision first. Above them it SHALL show "Not spent (estimate)" for the last prices of all skipped waits and "Moved to goals" for the confirmed funding. Each figure SHALL say that it is for all time, because the rows are for 30 days. The two figures SHALL stay separate and SHALL have no sum. Hidden amounts SHALL hide the two figures. A removed wait SHALL NOT show.

#### Scenario: One skipped and one bought purchase

- **WHEN** a person skipped a purchase of 80 EUR and bought a purchase of 30 EUR this week
- **THEN** the section shows both purchases and "Not spent (estimate)" of 80 EUR

### Requirement: Budget line of a purchase check

On iPhone, the answer and the budget line of a purchase check, and the budget line of a Wallet payment, SHALL show the amount that is left in the budget after the purchase, or the amount that goes over it. The line SHALL use the exact amount to decide that the purchase goes over the budget, not the rounded amount. When the amount comes from a currency conversion or was rounded, the amount SHALL show the "≈" mark, as on Overview and Planning, and VoiceOver SHALL say "about". With hidden amounts, the line SHALL show no mark and VoiceOver SHALL say that amounts are hidden.

#### Scenario: Over by less than a cent

- **WHEN** the budget has 0.004 EUR less than the price, in English
- **THEN** the line shows "Over by ≈ €0.00"
- **AND** VoiceOver says "Over by about 0.00 euros"

#### Scenario: Converted price

- **WHEN** the price is in another currency and 90 EUR stays in the Household budget, in English
- **THEN** the line shows "≈ €90.00 left in Household"

#### Scenario: Answer for a converted price

- **WHEN** a price in USD goes 243.27 EUR over the Monthly budget, in English
- **THEN** the answer shows "Over Monthly budget by ≈ €243.27."
- **AND** VoiceOver says "Over Monthly budget by about 243.27 euros."
