# Spec Delta

## MODIFIED Requirements

### Requirement: Root header ownership preserves app content

Each accepted root SHALL keep its app-provided root content below the system large title. Overview, Transactions, and Analytics SHALL render one period row there, and the row SHALL NOT replace that content. No root SHALL render a space Menu in its scroll content. In example mode the tab container SHALL show one example notice with the start-own-data command in its bottom accessory, on each root. No root SHALL render the notice in its scroll content. The notice SHALL remain available independently of period row visibility. While the software keyboard covers the tab container, the notice MAY be covered, and it SHALL be available again when the keyboard closes. The notice SHALL be one line. Its text SHALL NOT grow above the largest standard text size, and the Large Content Viewer SHALL show it at a larger size. When the name and the command do not fit in the line, the notice SHALL be one control that shows the command after one activation.

#### Scenario: Personal roots without an example banner

- **WHEN** the user opens each of the five accepted roots outside Search
- **THEN** no space Menu is rendered in the native scroll content
- **AND** Overview, Transactions, and Analytics each render one period row
- **AND** the effective target of the selected period is at least 44 by 44 points and does not cover the large title
- **AND** ordinary activation of the selected period opens the period menu

#### Scenario: Example roots keep their exit

- **WHEN** the isolated example is open on each accepted root
- **THEN** one example notice is shown in the bottom accessory of the tab container
- **AND** the root content holds no example notice
- **AND** the notice retains the start-own-data command

#### Scenario: Transactions Search keeps the example banner

- **WHEN** Search is presented on Transactions in the isolated example
- **THEN** the period row is absent
- **AND** the example notice and its exit are available while the software keyboard is closed
- **AND** closing Search restores exactly one period row

#### Scenario: Native List host keeps the visible space context

- **WHEN** the period row crosses the viewport boundary inside a native List host
- **THEN** positive visible intersection keeps only the content row, while complete occlusion yields exactly one plain inline period subtitle
- **AND** the measured root viewport is not inset twice and original activation, Search and return behavior remain intact

#### Scenario: Current native layouts remain intact

- **WHEN** the header is mounted on the current Overview and List roots
- **THEN** Overview keeps its existing ScrollView and content
- **AND** the List roots keep their native List
- **AND** a collapsed native navigation bar of Overview, Transactions, or Analytics shows the plain period subtitle

#### Scenario: Example disclosure retains a submitted Search context

- **WHEN** the isolated example Search submits its unique amount query 30.80 in English or 30,80 in Russian
- **THEN** pre-submission Search exposes its keyboard and sole native Close while hiding the period row, and native Return dismisses the keyboard while retaining exact query, exactly one real matching event ending 000000000084 and selected Transactions
- **AND** when the name and the command do not fit in the line, the one enabled hittable notice control shows the actual exit command after one activation and removes it after one dismissal, retaining query, real record and root throughout
- **AND** actual collapsed/expanded content visibility is checked without relying on framework-private or English image identifiers
- **AND** the lazy result is reached within eight native movements, with the existing 44-point positive drag floor and unchanged gesture timings, and the notice needs no movement; bounded uptime and geometry observations preserve the original synchronization
- **AND** after result/exit checks, an explicit native field tap may restore focus solely for Close; no result traversal follows that focus tap and passive exact-query/root checks remain
- **AND** Close restores the unique period row and clears prior query and localized Clear search and filters action; reopened Search is proved empty before typing and resubmitting the same real query
- **AND** a second activation of the notice, actual exit activation and setup persistence after relaunch remain required, without requiring keyboard focus to survive the notice interaction

#### Scenario: Complete example poses use a fixed lifecycle boundary

- **WHEN** the complete example journey has passed all Portrait assertions
- **THEN** the fixture terminates and relaunches once with the same arguments and isolated real store before Landscape
- **AND** each pose retains all five roots, real period menu commands, submitted Search query and result, notice command visibility and Close/reopen checks
- **AND** the real example exit and persisted personal setup after relaunch remain required once after both poses
- **AND** failure before the fixed boundary remains fatal, with no action retry, idle override or deadline increase
- **AND** the original iPad navigation and rotation methods keep their continuous app lifetime and all cross-rotation state assertions

#### Scenario: Minimized Russian diagnostic preserves public postconditions

- **WHEN** the separate Russian largest-text diagnostic opens only Transactions in Landscape Left in a fresh isolated example
- **THEN** it retains all submitted-query, real-record, notice-command, Close/reopen-empty, real-exit and relaunch postconditions above
- **AND** only unrelated all-root visits and the second pose are omitted for diagnosis; both complete English and Russian journeys remain required with original native limits and no acceptance credit from preparation

#### Scenario: Lazy control absence does not abort observation

- **WHEN** a requested real result is not yet realized after a bounded native movement
- **THEN** the diagnostic records an explicit unrealized-control marker instead of resolving that absent element's identifier
- **AND** the existing eight-movement limit, measured viewport, gesture, exact query/result and fatal failure assertions remain unchanged
- **AND** an absent control cannot be accepted as a successful result or cause a second activation attempt
