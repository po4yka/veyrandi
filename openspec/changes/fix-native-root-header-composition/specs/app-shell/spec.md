## ADDED Requirements

### Requirement: Root header ownership preserves app content

Each accepted root SHALL render one concrete native space Menu below the system large title without replacing app-provided root content. The app-provided example banner SHALL remain available independently of space Menu visibility.

#### Scenario: Personal roots without an example banner

- **WHEN** the user opens each of the five accepted roots outside Search
- **THEN** one current-space Menu is rendered in the native scroll content
- **AND** its effective target is at least 44 by 44 points and does not cover the large title
- **AND** ordinary activation opens the selected current-space row and Settings

#### Scenario: Example roots keep their exit

- **WHEN** the isolated example is open on each accepted root
- **THEN** the current-space Menu and the existing example banner are both available
- **AND** the banner retains its existing start-own-data command

#### Scenario: Transactions Search keeps the example banner

- **WHEN** Search is presented on Transactions in the isolated example
- **THEN** the space Menu is absent
- **AND** the example banner and its exit remain available
- **AND** closing Search restores exactly one space Menu

#### Scenario: Native List host keeps the visible space context

- **WHEN** the original space Menu crosses the measured viewport boundary inside a native List host
- **THEN** current geometry is compared in one coordinate plane even when a named ancestor lookup is unavailable inside the cell
- **AND** positive visible intersection keeps only the content Menu, while complete occlusion yields exactly one plain inline space name
- **AND** the measured root viewport is not inset twice and original activation, Search and return behavior remain intact

#### Scenario: Current native layouts remain intact

- **WHEN** the header is mounted on the current Overview and List roots
- **THEN** Overview keeps its existing ScrollView and content
- **AND** the List roots use a native Section header for the space command
- **AND** a collapsed native navigation bar shows the plain space subtitle

#### Scenario: Example disclosure retains a submitted Search context

- **WHEN** the isolated example Search submits its unique amount query 30.80 in English or 30,80 in Russian
- **THEN** pre-submission Search exposes its keyboard and sole native Close while hiding the space Menu, and native Return dismisses the keyboard while retaining exact query, exactly one real matching event ending 000000000084 and selected Transactions
- **AND** at accessibility text sizes the one enabled hittable native image-containing disclosure control exposes actual exit content after one expansion activation and removes it after one collapse activation, retaining query, real record and root throughout
- **AND** actual collapsed/expanded content visibility is checked without relying on framework-private or English image identifiers
- **AND** lazy result and banner/exit controls are reached independently within eight native movements, with existing44-point positive drag floor and unchanged gesture timings; bounded uptime and geometry observations preserve the original synchronization
- **AND** after result/exit checks, an explicit native field tap may restore focus solely for Close; no result traversal follows that focus tap and passive exact-query/root checks remain
- **AND** Close restores the unique Menu and clears prior query and localized Clear search and filters action; reopened Search is proved empty before typing and resubmitting the same real query
- **AND** re-expansion, actual exit activation and setup persistence after relaunch remain required, without requiring keyboard focus to survive disclosure interaction

#### Scenario: Complete example poses use a fixed lifecycle boundary

- **WHEN** the complete example journey has passed all Portrait assertions
- **THEN** the fixture terminates and relaunches once with the same arguments and isolated real store before Landscape
- **AND** each pose retains all five roots, real Menu commands, submitted Search query and result, disclosure visibility and Close/reopen checks
- **AND** the real example exit and persisted personal setup after relaunch remain required once after both poses
- **AND** failure before the fixed boundary remains fatal, with no action retry, idle override or deadline increase
- **AND** the original iPad navigation and rotation methods keep their continuous app lifetime and all cross-rotation state assertions

#### Scenario: Minimized Russian diagnostic preserves public postconditions

- **WHEN** the separate Russian largest-text diagnostic opens only Transactions in Landscape Left in a fresh isolated example
- **THEN** it retains all submitted-query, real-record, disclosure-content, Close/reopen-empty, real-exit and relaunch postconditions above
- **AND** only unrelated all-root visits and the second pose are omitted for diagnosis; both complete English and Russian journeys remain required with original native limits and no acceptance credit from preparation

#### Scenario: Lazy control absence does not abort observation

- **WHEN** a requested real result, banner or exit is not yet realized after a bounded native movement
- **THEN** the diagnostic records an explicit unrealized-control marker instead of resolving that absent element's identifier
- **AND** the existing eight-movement limit, measured viewport, gesture, exact query/result and fatal failure assertions remain unchanged
- **AND** an absent control cannot be accepted as a successful result or cause a second activation attempt

## MODIFIED Requirements

### Requirement: Active space is visible

Outside active Transactions Search, the active space name SHALL appear in the native scroll header directly below the system large title on every root. A collapsed inline navigation title SHALL show the plain space name. The sidebar header on an iPad SHALL also show the active space name. The space avatar SHALL show the first character of the space name without a change of case.

#### Scenario: Space name on every root

- **WHEN** each root is shown outside active Transactions Search
- **THEN** its native scroll header shows the name of the active space
- **AND** its collapsed inline title shows the plain space name

#### Scenario: Monogram

- **WHEN** the space name is "Personal", "Личное", or "home"
- **THEN** the monogram is "P", "Л", or "h"

#### Scenario: Empty name

- **WHEN** the space name is empty
- **THEN** the monogram is empty
- **AND** the app keeps running

### Requirement: Root toolbar

Every root SHALL show a system large title. Outside active Transactions Search, a native scroll header directly below it SHALL show the space-name Menu. A collapsed inline navigation title SHALL show the plain space name. Its navigation bar SHALL show the space avatar at the leading edge, a context item, a More menu, and an Add button with a text label. The avatar SHALL be a system toolbar control with the glass capsule that the system draws around it. Its frame SHALL be at least 44 points wide and at least as high as the Add button. At accessibility text sizes and at regular width, Add MAY show its symbol only, and its accessibility label SHALL stay "Add". The top tab bar of an iPad leaves no room for the labeled button, and the system would move it into an overflow button. A pushed page SHALL show the system back control. It SHALL NOT inherit the root toolbar items. A page MAY add its own items.

#### Scenario: Toolbar on every root

- **WHEN** each of the five roots is shown on an iPhone
- **THEN** it shows the avatar, the context item, the More menu, and the Add button with its text label

#### Scenario: Toolbar on an iPad

- **WHEN** each root is shown on an 11-inch iPad or iPad mini in portrait with the top tab bar, at default or largest Russian text size
- **THEN** the navigation bar shows the avatar, the context item, the More menu, and the Add button, and Add may show its symbol only
- **AND** its accessibility label is the localized Add label ("Add" in English or "Добавить" in Russian)
- **AND** the system overflow button does not replace Add

#### Scenario: Avatar hit area

- **WHEN** a root is shown
- **THEN** the frame of the avatar control is at least 44 points wide
- **AND** it is at least as high as the frame of the Add button

#### Scenario: Pushed page

- **WHEN** the Ask AI page is open
- **THEN** the navigation bar shows the system back control and the page title
- **AND** it shows no avatar, no More menu, and no Add button

### Requirement: Space menu

The space name in the native scroll header directly below the system large title SHALL open a menu. In the collapsed inline title, the subtitle is plain text. The menu SHALL list the active space with a checkmark and a Settings command. The Settings command SHALL open the Settings sheet. The menu SHALL NOT list New space, Join, or another space until spaces persist.

#### Scenario: Open the space menu

- **WHEN** the user activates the space-name Menu in the native scroll header below the system large title
- **THEN** the menu lists the active space with a checkmark and a Settings command
- **AND** it lists nothing else

#### Scenario: Collapse and restore the space header

- **WHEN** the user scrolls Overview or Transactions until the space menu leaves the viewport
- **THEN** the native inline subtitle shows the plain space name without a menu action
- **AND** returning to the first content header restores the menu and its active space and Settings commands

#### Scenario: Transactions search and the space header

- **WHEN** Transactions is shown before Search is active
- **THEN** its native Search drawer precedes the scrollable space header
- **WHEN** Search becomes active
- **THEN** the space menu is hidden
- **AND** an existing example-data banner and its action to start with the person's own data remain available

#### Scenario: Settings command

- **WHEN** the user chooses Settings in the space menu
- **THEN** the Settings sheet opens

#### Scenario: Partial visibility and rotation keep one space context

- **WHEN** any positive part of the original space Menu remains inside the actual native content viewport, including after a partial scroll rest or rotation
- **THEN** no duplicate inline space subtitle is shown
- **AND** after the Menu completely leaves the viewport exactly one plain inline space name is shown
- **AND** returning to the original visible Menu removes that subtitle and preserves ordinary Menu activation
