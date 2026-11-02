## ADDED Requirements

### Requirement: Investment input completion preserves the active financial editor

New investment holding and investment-opening correction SHALL expose one native Done action while an input is focused, retain the existing explicit review/save authority, and complete the unchanged financial journey without invalid-frame runtime warnings. Done SHALL clear focus without saving, changing raw input or granting hidden-value access.

#### Scenario: Native completion in the two observed forms

- **WHEN** a user edits a field in New investment holding or Edit investment opening
- **THEN** one Done and the unchanged Save or Review command remain available through native form-owned actions
- **AND** focused compact-height input places Done in native topBarLeading beside the existing Cancel, with the unchanged Save or Review as the sole confirmationAction, while focused accessibility-size regular-height input places only Done in the native bar and the original sole Save or Review in the footer
- **AND** placement decisions use the mounted form environment; no unmounted toolbar helper reads its own environment for those decisions
- **AND** ordinary regular-height placement remains unchanged and ending focus hides Done without duplicating Save or Review
- **AND** Done dismisses the keyboard, disappears afterward and retains the exact raw input without saving
- **AND** financial parsing, command eligibility, retained review, unknown outcome and privacy behavior remain unchanged
- **AND** the original SDK runtime-warning array must be empty for qualification

#### Scenario: Largest English input rotates without replacing its responder

- **WHEN** the native Position quantity field is active at the largest accessibility text size and the form rotates between portrait and landscape
- **THEN** its complete caption and raw value remain inside the actual clear viewport with the same focused field and keyboard present before Done
- **AND** Done and Save or Review remain unique, fully in the native navigation bar or clear viewport, at least 44 by 44 points and separate from each other, Cancel, the field, caption and actual keyboard or system input assistant
- **AND** no pose is skipped, no font is capped and no retap, delay or focus rewrite substitutes for responder continuity
- **AND** one ordinary Done tap dismisses the keyboard and preserves raw 10 for creation or raw 12 for correction

#### Scenario: Correction retains the exact accepted financial facts

- **WHEN** a real holding with quantity 10, full cost 100 and ownership 50% is corrected to quantity 12 and full cost 0.0001 then reopened
- **THEN** the same owner retains those exact corrected facts, ownership 50% and unchanged account cash 500
- **AND** the existing real review, Save, acknowledged completion and relaunch assertions remain required
- **AND** failure or unknown states cannot be accepted as success or silently discarded


#### Scenario: Complete native row is arranged before entering input

- **WHEN** the real New Holding field is outside the clear native Form body at largest text
- **THEN** the fixture makes at most four native drags inside the current measured Form viewport until the unique field and its complete same-cell numeric caption are visible and the field is hittable
- **AND** Name and Quantity unit use their native inline TextField label rather than an invented separate caption
- **AND** original window pixels, full hierarchy and observed viewport/target frames are captured before assertions and one ordinary field tap
- **AND** the unique Form, exact modal navigation bar and sole current Review or Save command share one exact native Window; a safe-area footer may be a sibling of the Form
- **AND** matching global and window command identity/frame plus complete finite Form/bar/command bounds and the footer below navigation are required; missing, duplicate, both or foreign-window commands fail without another ownership path
- **AND** only an immediately adjacent outward representable shared edge is coalesced for Window containment; a second neighbor, real subpixel or pixel overflow and invalid geometry remain rejected without changing raw viewport or gesture coordinates
- **AND** failed arrangement fails the method without changing focus, retrying the tap, increasing a timeout or claiming focused-input geometry acceptance


#### Scenario: Complete Known cost row is arranged before its single native action

- **WHEN** the unique Known cost switch and its same-cell caption are not wholly inside the current New Holding Form body
- **THEN** the fixture makes at most four native drags inside that measured Form viewport until the complete unique row and caption are clear, enabled and hittable
- **AND** original window pixels, full hierarchy and measured target/viewport frames are captured before assertions and the existing single trailing-centre switch action
- **AND** its original bounded value readback, exact financial input, retained review and failed-Save assertions remain unchanged
- **AND** invalid, ambiguous or unreachable geometry fails without a tap, retry, new timeout or feedback acceptance claim


#### Scenario: Complete native action labels remain inside their own targets

- **WHEN** the largest English focused quantity is observed in portrait or landscape in either Investment form
- **THEN** the original window and full hierarchy are retained before the existing uniqueness and finite-geometry assertions
- **AND** screenshots of the exact unique native Done and Save or Review targets are both retained before text recognition
- **AND** native text recognition must read all complete ordered lines inside that target's own original pixels and the existing ShellTextReading.reading result must equal the entire expected action phrase, without recognition hints, custom words, altered pixels or discarded observations
- **AND** every original text observation must have finite, nonempty normalized bounds wholly inside the unit capture rectangle through the existing ShellFrameContainment policy before its reading is accepted; only the existing immediate-neighbor edge rule applies, without an added epsilon, crop, filter or fallback
- **AND** a clipped or overflowing label fails even when AX bounds, labels, hittability and 44-point geometry pass
- **AND** all original geometry, focus, raw-input, command, timeout and financial assertions remain required


#### Scenario: Acknowledged holding creation reaches its completion action

- **WHEN** native holding creation has acknowledged Holding saved and its Done is below the current completion Form viewport
- **THEN** the fixture binds the unique native Form containing that acknowledgement and makes at most four native upward movements only inside that same completion Form
- **AND** one exact Done must be unique in that Form and the app, enabled, hittable and wholly inside the finite Form/window viewport below its native modal navigation before one tap
- **AND** original native-window pixels, full AX and observed owner/action frames are retained before the reach assertion and tap
- **AND** ambiguous or unreachable completion fails and stops the journey without a retry tap or increased timeout
- **AND** all original accepted financial facts, single Save, correction/review/relaunch and no-scroll failed-Save feedback assertions remain required


#### Scenario: A complete action label wraps across native lines

- **WHEN** the original action target contains Save and holding on two complete native lines
- **THEN** action-only recognition reads both ordered lines and compares the whole phrase after recognition
- **AND** partial words, missing words, duplicate observations or additional text fail exact phrase equality
- **AND** monetary NativeExactValuePixels recognition, contrast floors and every original financial assertion remain unchanged


#### Scenario: Intrinsic action text participates in native toolbar sizing

- **WHEN** a focused Investment form exposes a native bar action, including Done alone at a regular height
- **THEN** shared toolbar Done uses the existing Goal control pattern: its unchanged Text label has horizontal ideal sizing followed by a minimum44 frame and content shape, and its native Button uses plain style followed by horizontal ideal sizing on that whole control; compact Save or Review keeps its existing automatic native styling and Button-owned minimum44 frame
- **AND** only shared toolbar Done uses that existing plain-style label pattern; no fitted sizing or new sizing policy changes another action
- **AND** creation Save and compact opening correction retain native automatic measurement without an added horizontal fixed-size request
- **AND** the complete Done title and its declared native target must fit together; ideal label sizing must not allow glyphs to escape its actual target
- **AND** no label-level fixed size or frame lets glyphs escape a smaller native Button; no guessed width, font cap or shortened phrase replaces complete target text
- **AND** each action, identifier, disabled state and regular footer remain unchanged; regular-height Done keeps its existing trailing placement
- **AND** the original strict whole-target phrase and complete-geometry checks must pass before qualification

#### Scenario: Compact opening action keeps its complete native title

- **WHEN** focused compact-height opening correction exposes Review opening changes, Save or Check save status
- **THEN** the actual automatic native Button is the sole confirmationAction, without a horizontal fixed-size request or a change to its complete localized title
- **AND** the title remains inside its own native target without drawing into Done, Cancel or another action
- **AND** the minimum44 target, content shape, identifiers, callbacks, eligibility, parsing, retained failure and unknown-outcome authority remain unchanged
- **AND** no label-level sizing, guessed width, font cap, shortened phrase or relaxed OCR/geometry assertion substitutes for the complete original native journey


#### Scenario: Focused row responds to its native visible scroll viewport

- **WHEN** the actual Investment scroll view visible rectangle changes size during keyboard or rotation layout
- **THEN** the existing focused whole-row ID is centered using the unchanged native proxy anchor
- **AND** only visible-rectangle size triggers recentering; content-offset-only changes do not feed back into another recenter
- **AND** the same complete caption, raw value, keyboard continuity, full action phrases and geometry assertions remain mandatory with no postrotation fixture gesture

#### Scenario: Original retained-review Settings reach preserves its failure boundary

- **WHEN** the original retained Investment journey reaches Unfinished changes through Settings
- **THEN** full original window pixels, app hierarchy and exact Form/window/navigation/Close/target counts and frames are retained before reach, before each original at-most-four upward gestures and before its unchanged final assertions
- **AND** the original global gesture receiver, four-movement limit, reach assertions, one target tap and timeouts remain unchanged
- **AND** ambiguous or absent owners are recorded without selecting another owner or claiming that the target was reached


#### Scenario: Compact completion uses the opposite native toolbar side

- **WHEN** focused compact-height input makes saveInToolbar true in either Investment form
- **THEN** the unchanged shared Done uses native topBarLeading beside the existing outer Cancel, and the unchanged Save or Review is the sole confirmationAction
- **AND** only shared Done uses the existing Goal plain-style ideal-label pattern plus whole-Button horizontal ideal sizing; no explicit ToolbarSpacer, fitted style, guessed width, title-role change or font cap is added
- **AND** each action retains its complete original title and at-least44-point native target with content shape; Save or Review keeps its automatic style
- **AND** when saveInToolbar is false, Done keeps its existing regular-height trailing placement and the footer composition remains unchanged
- **AND** every original responder, action, raw-input, financial, whole-target OCR, geometry and native-limit assertion still decides qualification

#### Scenario: Direct opening Review facts use their observed order and viewport

- **WHEN** assertValue reads an original or corrected opening fact in the explicitly identified direct native.investment.opening.form
- **THEN** the fixture binds one current Form, Edit investment opening bar, app window and Save owner, with finite geometry, one positive app PID and no keyboard
- **AND** actual source-backed opening facts and that Save owner establish the pending Review state without a nonexistent reviewed identifier
- **AND** the unchanged existing viewport helper measures the clear native body, including its actual scroll indicators and footer action boundary
- **AND** each realized original/corrected fact identifier is unique globally and in that same Form, and its explicit source order supplies the direction only when a missing target has consistent fully visible anchors
- **AND** missing Original with realized Corrected anchors moves down; the opposite order moves up; a realized target uses only its actual complete-frame relation to the clear viewport
- **AND** absent ordered targets use the existing slow native owner pan between the two44-point internal edges of the actual clear viewport; realized targets retain their current center calculation and half-viewport travel limit
- **AND** both direct Review and holding-detail readout callers use this measured movement policy; no whole-owner swipe, extra movement or guaranteed displacement is added
- **AND** at most the original four native Form gestures are allowed, with no arbitrary fallback direction, extra route, tap, focus change, dismissal, retry or timeout increase; only the separately approved normalized Form comparison has a local physical-edge limit
- **AND** missing or conflicting owners, anchors, frame direction or Review state fail closed with original facts, full AX and full-window pixels
- **AND** the existing ten-second existence and exact expected-value assertions, one actual Review/Save and all financial, retention, cash and relaunch checks remain unchanged
- **AND** the retained generic Review List and unrelated callers keep their existing behavior; the shared holding-detail movement change requires its complete original journey to pass again

#### Scenario: Numeric keyboard keeps native completion reachable on iPad

- **WHEN** a numeric field is active in New investment holding or Edit investment opening on iPhone or iPad
- **THEN** both shared numeric-field builders use the native numbers-and-punctuation keyboard with autocorrection disabled
- **AND** the exact raw input, locale parsing, precision, hidden-value projection and financial calculations remain unchanged
- **AND** the original Done action must remain enabled and hittable without a decimal-pad preview popover blocking the form
- **AND** Done clears focus without Save; the unchanged complete journeys must retain every original keyboard, financial, caption, action, rotation, warning and lifecycle assertion
- **AND** no fixture dismissal, extra overlay tap, retry or weaker assertion can replace a reachable native Done action


#### Scenario: Committed opening failure recovery and current Save title
- **WHEN** the retained opening command fails to save
- **THEN** the existing pinned failure message and known-failure Review again action remain visible above Save, while an unknown outcome retains Check save status and no Review again
- **AND** both regular and compact primary controls use the committed Save title with the same identifier, action and eligibility
- **AND** the existing keyboard completion, measured arrangement, exact original/corrected facts, retained review and financial recovery assertions remain required

#### Scenario: Direct Review Form discovery uses a baseline-bound physical limit

- **WHEN** the approved direct opening Review fixture compares normalized Form stability before reading an original or corrected fact
- **THEN** only positionOpeningReviewFact compares corresponding unrounded Form edges with at most one physical pixel difference at the actual native capture scale
- **AND** a private Investment-only comparison rejects nonfinite raw origins or sizes, nonpositive sizes or scale, nonfinite scale or physical coordinates, and any edge difference greater than one pixel
- **AND** every Form record matches both the original baseline and previous accepted record, so permitted residuals cannot accumulate
- **AND** the native window, navigation bar and Save keep the unchanged shared comparison and current window containment; exact unique owners, unchanged positive PID, no keyboard, Save eligibility and current clear-viewport validation remain required
- **AND** fact geometry and final visibility retain their existing native containment, unique global/scoped identities and exact value gates, with no local pixel allowance
- **AND** absent/realized gesture geometry, native settings, four-total cap, ten-second value gate and every original action-pixel, financial, retention, cash, rotation, warning and relaunch assertion remain unchanged
- **AND** the shared helper, current holding readout, retained generic Review, unrelated callers and production forms remain unchanged
- **AND** actual Swift regressions cover the observed Form, one-pixel and over-bound edges, invalid or negative raw measurements, overflow and excessive baseline drift; arithmetic-model results do not qualify Swift/CoreGraphics or native acceptance


#### Scenario: A clipped native selection action is revealed inside its own popup

- **WHEN** the permitted native page exposes one Select All Button whose complete row is outside its actual popup viewport
- **THEN** the fixture identifies one app window, one CollectionView, its unique direct native Other owner, the same enabled action, one keyboard and the current assistant boundary
- **AND** finite positive raw rectangles and finite derived edges define the actual popup/window intersection above the keyboard and assistant; a virtual collection frame does not replace that viewport
- **AND** at most one measured slow native pan stays inside that popup with44-point internal vertical margins and moves toward the observed action; an oversized, horizontally clipped, ambiguous or unsafe target fails without a gesture
- **AND** the same positive app PID, caller-owned editor, original field frame and raw value remain bound before and after the pan
- **AND** window, physical popup, clear viewport, keyboard, assistant, action identity and size remain unchanged; virtual collection vertical translation is permitted only with measured action progress toward the viewport center
- **AND** the complete resulting action must pass all original enabled, hittable,44-point, window/collection and keyboard-clear containment checks plus actual popup containment before one Select All activation
- **AND** original before/after pixels, AX and geometry are retained; there is no second pan, second page, selection fallback, keyboard dismissal, retry, sleep or timeout increase
- **AND** no Form gesture is added; all original raw, financial, privacy, Done/Save, rotation, warning, lifecycle and relaunch assertions remain required
