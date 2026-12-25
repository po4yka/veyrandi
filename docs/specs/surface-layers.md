---
paths:
  - Sources/VeyrandiPresentation/Lumen.swift
  - Sources/VeyrandiPresentation/Optics/LumenVeil.swift
  - Sources/VeyrandiPresentation/Optics/LumenLightField.swift
  - Sources/VeyrandiPresentation/Optics/LumenLight.metal
  - Sources/VeyrandiUI/DesignSystem/Lumen.swift
  - Sources/VeyrandiUI/DesignSystem/LumenSurface.swift
  - Sources/VeyrandiUI/DesignSystem/LumenLight.swift
  - Sources/VeyrandiUI/DesignSystem/LumenListSurface.swift
  - Sources/VeyrandiUI/DesignSystem/LumenOpticsRecipe.swift
  - Sources/VeyrandiUI/DesignSystem/LumenSheetGround.swift
---
# surface-layers Specification

## Purpose
This capability defines the surface layers of a screen on iPhone and iPad: the neutral page, the opaque card for content, and Liquid Glass for controls and floating elements. It also defines the light, which is in the hero zone of the Overview root only. It states where each layer appears, the contrast that text keeps on it, and its behavior with the system accessibility settings.

## Requirements

### Requirement: Opaque content surface

A content card and a list section SHALL have the opaque card color, with the edge line of the design system. The surface SHALL NOT show the light through it, SHALL NOT have a color wash of its subject, SHALL have no shadow, and SHALL NOT contain a second card surface. The card of the entry form MAY have a lighter edge line in light appearance, because its sheet has no other card. Increase Contrast SHALL keep the plain edge there.

#### Scenario: Card below the hero light

- **WHEN** an Overview card is at a place where the hero light is behind the page, in light or dark appearance
- **THEN** the card surface is the card color, and the light does not change it

#### Scenario: Root list section

- **WHEN** the Transactions, Planning, Capital, or Analytics root shows a list section
- **THEN** the section surface is the opaque card color with the edge line

#### Scenario: Tile of a subject with a color

- **WHEN** an Overview tile shows a category, the net worth, or the liabilities
- **THEN** the tile surface is the card color with no wash of the color of the subject

#### Scenario: No shadow

- **WHEN** a card is shown in light appearance
- **THEN** no shadow is drawn around it

### Requirement: Text contrast on the card

Text on a card SHALL keep a contrast of 4.5 to 1 or more against the opaque card color, in light and dark appearance. This floor SHALL apply to the secondary ink, the palette tint, and the status text colors.

#### Scenario: Each appearance

- **WHEN** the contrast of each of these text colors is calculated on the card color in light and dark appearance
- **THEN** the lowest value is 4.5 to 1 or more

#### Scenario: A value below the floor

- **WHEN** the card color or a text color is changed so that one pair is below 4.5 to 1
- **THEN** the contrast check fails and names the pair

### Requirement: Card with accessibility settings

With Reduce Transparency, a card SHALL be the same opaque card color. With Increase Contrast, a card SHALL be the opaque card color of Increase Contrast, with its plain edge.

#### Scenario: Reduce Transparency

- **WHEN** Reduce Transparency is on
- **THEN** each card surface is the opaque card color

#### Scenario: Increase Contrast

- **WHEN** Increase Contrast is on
- **THEN** each card surface is the opaque card color of Increase Contrast, with its plain edge

### Requirement: Liquid Glass on floating elements

An element that floats above content SHALL use Liquid Glass and SHALL NOT use a system material fill. The elements are the record undo banner, the budget undo banner, the floating card and the pin labels of the Places report, and the edge bars. The text, actions, identifiers, and timing of an element SHALL NOT change when its surface changes to glass.

#### Scenario: Undo banner

- **WHEN** a record or a budget change shows its undo banner
- **THEN** the banner surface is Liquid Glass
- **AND** the message, the Undo action, the Close action, and the announcement are the same as before

#### Scenario: Places card

- **WHEN** the Places report shows the card of a selected place above the map
- **THEN** the card surface is Liquid Glass

#### Scenario: Places pin label

- **WHEN** the Places report shows a pin with its label above the map
- **THEN** the label surface is Liquid Glass

#### Scenario: Edge bar on a page

- **WHEN** a page shows the Ask AI composer, the footer of the AI change preview, or a sharing banner
- **THEN** the bar is one Liquid Glass element that is inset from the screen edges
- **AND** it does not use the system bar material

#### Scenario: Reduce Transparency on glass

- **WHEN** Reduce Transparency is on and a floating element is shown
- **THEN** the element follows the system form of Liquid Glass and its text stays legible

### Requirement: Glass is not a content surface

A card, a list row, a chart, and an amount SHALL NOT use Liquid Glass. View code outside the design system SHALL NOT apply a glass effect or a system material fill to a surface. System bars and the system glass button styles are not part of this rule.

#### Scenario: Source check

- **WHEN** the lint check runs on view code that applies a glass effect or a system material fill outside the design system
- **THEN** the check reports the file and the line, and fails

#### Scenario: Design system source

- **WHEN** the lint check runs on the current view code after this change
- **THEN** it reports no surface finding

### Requirement: Neutral page outside the Overview hero

Each root other than the Overview root, each pushed page, and the Settings cover SHALL show the neutral page color with no light. Their cards, form sections, and list sections SHALL have the opaque card color. The state of a root, such as a budget that is over or a negative net worth, SHALL show in its figure and its chart and SHALL NOT change the page.

#### Scenario: Another root

- **WHEN** the person opens the Transactions, Planning, Capital, or Analytics root
- **THEN** the page is the neutral page color with no light, in light and dark appearance

#### Scenario: Budget over its limit

- **WHEN** the Planning root shows a budget that is over its limit
- **THEN** the page is the same neutral page as with a budget in its limit

#### Scenario: Detail page

- **WHEN** the person opens a transaction, an account, a budget, or a goal from a root
- **THEN** the page is the neutral page with no light, and each section surface is the opaque card color

#### Scenario: Settings cover

- **WHEN** the person opens Settings
- **THEN** the cover is the neutral page with no light

### Requirement: Sheet surfaces

A sheet SHALL keep the system sheet background and SHALL show no light. In dark appearance, a translucent layer of the page color MAY cover the ground of a sheet where its text needs the contrast. Its form and list sections SHALL have the card surface of the design system. A sheet SHALL have at most one Liquid Glass element: one primary action with the system glass button style, docked at the bottom. An edge bar in a sheet SHALL be that one action.

#### Scenario: Sheet with a form

- **WHEN** a sheet shows a form
- **THEN** the sheet background is the system sheet background with no aurora
- **AND** each form section surface is the card surface

#### Scenario: One glass action

- **WHEN** a sheet shows its primary action docked at the bottom
- **THEN** that action is the only Liquid Glass element in the sheet

#### Scenario: Second glass element

- **WHEN** the lint check runs on a sheet that has a custom glass panel or a second glass action
- **THEN** the check or the design review reports it as a finding

### Requirement: Touch area of the primary action

The touch area of the primary action SHALL end at its drawn edge and SHALL be at least 44 by 44 points. A touch in the space around the action SHALL NOT start the action. A field that is visible above a docked action SHALL receive each touch on it. The rule [`docked-action-bar`](../rules.md#source-rules) checks the modifier that docks the action.

#### Scenario: Touch on a field directly above the docked action

- **WHEN** a field of a form is fully visible directly above the docked Save button and the person touches the field
- **THEN** the field gets the focus
- **AND** the form saves nothing

#### Scenario: Touch beside the docked action

- **WHEN** the person touches the empty space between the docked Save button and the edge of the screen
- **THEN** the form saves nothing

### Requirement: Rows behind a dock

A dock is the bar at the bottom of a screen that holds the primary action. When a dock holds a text or a control that is not glass, for example Done or the reason why Save is off, the system scroll edge effect SHALL cover the rows behind the dock, so that no row is readable at the place of that text or control. A touch on the covered rows SHALL start nothing. When a dock holds only the glass action, the rows SHALL stay visible around it. Assistive technology SHALL find each control of a dock one time.

#### Scenario: Done above a scrolled form

- **WHEN** the limit field of the budget form has the focus and the row of the start date is behind the dock
- **THEN** the person reads only "Done" at the place of the Done button

#### Scenario: Only the primary action

- **WHEN** the person taps Done
- **THEN** the dock holds only the primary action, and the rows around it are visible

### Requirement: Form of a custom glass element

A custom Liquid Glass element with one line of content SHALL be a capsule. With more than one line it SHALL be a rounded rectangle with the row radius of the design system. Its padding SHALL come from the spacing scale. Glass elements that are adjacent SHALL share one glass container.

#### Scenario: One line

- **WHEN** a floating element shows one line, such as an undo banner
- **THEN** its shape is a capsule

#### Scenario: More lines

- **WHEN** a floating element shows two or more lines, such as an undo banner with a message and its actions
- **THEN** its shape is a rounded rectangle with the row radius

#### Scenario: Adjacent elements

- **WHEN** two glass elements are next to each other at one edge
- **THEN** they are in one glass container and do not overlap as two separate glass surfaces

### Requirement: Graphic contrast on the layers

A graphic mark on the open page, on a card, or on the open page over the hero light SHALL keep a contrast of 3 to 1 or more, in light and dark appearance. The marks are the chart ink, the neutral chart color, each category color, the track, and the category tile mix. Text on the open page and on a card SHALL keep 4.5 to 1 or more. A mark that is below its floor SHALL get a new color; the floor SHALL NOT be lowered.

#### Scenario: Each mark and mood

- **WHEN** the contrast of each graphic mark is calculated on the open page, on a card, and on the open page over each mix of the surplus, deficit, and neutral moods, in light and dark appearance
- **THEN** the lowest value is 3 to 1 or more

#### Scenario: Text on the open page

- **WHEN** the contrast of the secondary ink, the palette tint, and the status text colors is calculated on the open page over each aurora mix
- **THEN** the lowest value is 4.5 to 1 or more

#### Scenario: A mark below the floor

- **WHEN** a category color, the card color, or an aurora limit is changed so that one mark is below 3 to 1
- **THEN** the contrast check fails and names the pair


### Requirement: Thread charts in one ink color

The thread charts outside the hero of the Overview root SHALL draw their threads in the ink color of the chart at a low opacity, with no mood gradient, no glow, no blur, and no moving light. The budget chart SHALL show the part over the limit in the overspend color, and the word "Over" SHALL stay as the cue with no color. The category flow of Analytics SHALL show a category color on the head of each branch and on its face line only. The goal mark SHALL keep its tint with no glow. With hidden amounts the marks SHALL keep their hidden forms, and each mark SHALL keep the contrast of the graphic marks above in light and dark appearance and with Increase Contrast.

#### Scenario: Budget within the limit

- **WHEN** the budget chart shows spending within the limit
- **THEN** every thread is the ink color of the chart, and no part of the chart has the overspend color or a glow

#### Scenario: Budget over the limit

- **WHEN** the budget chart shows spending over the limit
- **THEN** only the threads below the baseline, the baseline over them, and their curve have the overspend color

#### Scenario: Analytics category flow

- **WHEN** the category flow shows three categories in dark appearance
- **THEN** the threads and the bodies are the ink color, each branch head has its category color, and no light moves across the threads

### Requirement: Increase Contrast on the light

With Increase Contrast, text SHALL keep a contrast of 7 to 1 or more on each surface, also on the open page above the aurora. The aurora SHALL weaken as much as this floor needs, down to no aurora.

#### Scenario: Text on the open page

- **WHEN** Increase Contrast is on and the contrast of each text color is calculated on the open page over each aurora mix, in light and dark appearance
- **THEN** the lowest value is 7 to 1 or more

#### Scenario: Aurora strength changed

- **WHEN** the aurora strength for Increase Contrast is raised so that one text pair is below 7 to 1
- **THEN** the contrast check fails and names the pair

### Requirement: Charts on the card

A chart SHALL stay on its card. A gap between chart marks SHALL be transparent and SHALL NOT be filled with a second surface color. The category tile mix and the track contrast SHALL be calculated from the opaque card color.

#### Scenario: Split column

- **WHEN** a column of Over time is split into category parts on a card
- **THEN** the card shows through each gap between the parts

#### Scenario: Tile mix

- **WHEN** a category tile color is calculated for a card
- **THEN** the mix uses the opaque card color

### Requirement: Surfaces in an iPad window

An iPad window SHALL show one neutral page behind its columns. The navigation sidebar SHALL be system glass, and its rows SHALL have no card surface. The list column and the detail pane SHALL put content on the card surface. A popover SHALL stay a system popover.

#### Scenario: Two columns

- **WHEN** an iPad window shows a list column and a detail pane
- **THEN** the neutral page is behind both columns, and no column draws a light
- **AND** the system glass of the split view behind the list column stays, also where it makes a soft edge at the column divider

#### Scenario: Navigation sidebar

- **WHEN** the navigation sidebar is shown
- **THEN** its rows have no card surface and the sidebar surface is the system glass

#### Scenario: Popover

- **WHEN** a control opens a popover
- **THEN** the popover has the system popover surface, with no aurora and no custom glass

### Requirement: Layers in dark appearance

Dark appearance SHALL have the same layers as light appearance: the neutral page, the opaque card for content, Liquid Glass for controls and floating elements, and the light in the hero zone of the Overview root only.

#### Scenario: Root in dark appearance

- **WHEN** the Transactions root is shown in dark appearance
- **THEN** the page is the dark page color with no aurora, and the list sections have the dark card color

### Requirement: Whole-screen states on the open page

An empty state or an error that replaces the content of a whole screen SHALL sit on the open page with no card surface. An empty state of one block SHALL stay inside the card of that block.

#### Scenario: Empty root

- **WHEN** a root has no record to show and shows its empty state in place of the content
- **THEN** the empty state is on the open page, with no card surface

#### Scenario: Empty block

- **WHEN** one card of a page has nothing to show and the other cards have content
- **THEN** the empty message is inside that card

### Requirement: Tilt response of the light optics

While the light of the Overview root moves, a tilt of the device SHALL shift the light of the hero zone by a small distance. A card SHALL NOT change with a tilt. The way the person holds the device SHALL become the neutral position in some seconds. The directions of a tilt SHALL be those of the interface in each orientation of it.

#### Scenario: Tilt to a side

- **WHEN** the person tilts the device to a side while the Overview root is shown with the light optics
- **THEN** the light of the hero zone shifts by 16 points at most, and no card changes

#### Scenario: Device held still

- **WHEN** the person holds the device still at an angle for some seconds
- **THEN** the light returns to its place

#### Scenario: Landscape orientation

- **WHEN** the interface is in a landscape orientation with the light optics, and the person tilts the device to the right side of the screen
- **THEN** the light of the hero zone moves as it does for a tilt to the right side in the portrait orientation

### Requirement: Touch response of the light optics

A press on a card of the Overview root with the light optics SHALL send one ring of light from the point of the press through the light of the hero zone, which fades in about two seconds. The ring SHALL NOT show in a card or below the hero zone. The ring SHALL start when the finger has stayed on the card for about a tenth of a second with no move. A scroll that starts on a card SHALL NOT send a ring, and the press SHALL keep the action of the card. The response SHALL add no haptic.

#### Scenario: Press on a card

- **WHEN** the person presses a card of the Overview root
- **THEN** a ring of light goes out from the point of the press while the finger is down, and the action of the card runs when the finger lifts, as before

#### Scenario: Scroll from a card

- **WHEN** the person puts a finger on a card and moves it at once to scroll
- **THEN** no ring goes out, and the page scrolls as before

### Requirement: Responses stop with the light

The tilt response and the touch response SHALL run only while the curtain moves and the Tilt and touch effects switch is on. The curtain moves while the Overview root is on screen in a compact width, the scene is active, no sheet is above it, the thermal state is below serious, and Reduce Motion, Low Power Mode, Reduce Transparency, and Increase Contrast are off. The device motion sensor SHALL be read only in that state.

#### Scenario: Reduce Motion

- **WHEN** Reduce Motion is on and the person tilts the device or taps a card
- **THEN** the light does not change, and the motion sensor is not read

#### Scenario: Another screen

- **WHEN** the person opens another root or a pushed page
- **THEN** the motion sensor is not read

#### Scenario: Serious thermal state

- **WHEN** the thermal state of the device is serious and the person tilts the device or holds a finger on a card
- **THEN** the light does not change, and the motion sensor is not read

#### Scenario: Switch off

- **WHEN** the Tilt and touch effects switch is off and the person tilts the device or holds a finger on a card
- **THEN** the light does not change, and the motion sensor is not read

### Requirement: Motion values of the light optics stay in memory

The values of the device motion sensor SHALL be used only to draw the light. They SHALL NOT be stored, logged, or sent, and the read SHALL need no permission. The privacy manifest and the usage descriptions SHALL NOT gain an entry for it.

#### Scenario: Privacy declarations

- **WHEN** the change is complete
- **THEN** the privacy manifest and the usage descriptions are the same as before the change

#### Scenario: No record of the motion

- **WHEN** the source of the change is reviewed
- **THEN** no call writes a motion value to storage, a log, or the network

### Requirement: Light optics on the Overview root

In a compact width, the Overview root SHALL draw the light of its hero zone as an aurora in the colors of the mood of the month: a soft glow that fills the sky, and bands with a clear lower edge and a fine ray texture, with no single streaks. In light appearance the part of a band above its lower edge SHALL be brighter than white on a display with the range. In dark appearance the aurora SHALL be a tint only.

#### Scenario: Light appearance with the range

- **WHEN** the Overview root is shown in light appearance on a display with a high dynamic range and Low Power Mode is off
- **THEN** the curtain shows the colors of the mood, and the cores of its folds are brighter than the white of a card

#### Scenario: Light appearance with no range

- **WHEN** Low Power Mode is on in light appearance
- **THEN** the curtain shows the colors of the mood with no part brighter than white

#### Scenario: Dark appearance

- **WHEN** the Overview root is shown in dark appearance
- **THEN** the curtain is a tint in the colors of the mood, and no part of it is brighter than white

#### Scenario: Mood of the month

- **WHEN** the month changes from a surplus to a deficit
- **THEN** the colors of the curtain change to the deficit colors in a cross-fade

### Requirement: Light in the hero zone of the Overview root only

The Overview root SHALL show the light behind its hero zone only: the light SHALL be at its full strength behind the lead of the page, SHALL fade to the neutral page below the lead, and SHALL NOT be visible in the lower part of the screen. While the person scrolls the lead away, the light SHALL fade out, and the scrolled page SHALL be the neutral page. No other screen SHALL show the light.

#### Scenario: Top of the Overview root

- **WHEN** the Overview root is shown at the top of its scroll
- **THEN** the light of the mood is behind the hero figure, and the page below the lead is the neutral page color

#### Scenario: Scrolled Overview root

- **WHEN** the person scrolls the Overview root until the lead is off the screen
- **THEN** the page shows no light

#### Scenario: Back to the top

- **WHEN** the person scrolls back to the top
- **THEN** the light shows again behind the hero zone

### Requirement: Text contrast on the hero light

Text on the open page of the Overview root SHALL keep a contrast of 4.5 to 1 or more over the light of the hero zone, for the secondary ink, the palette tint, and the status text colors, in each mood and in light and dark appearance. The limits of the light SHALL come from a calculation with those text colors. In light appearance the color that is brighter than white SHALL be lighter than the page behind it, also when a display shows it as white.

#### Scenario: Each mood and appearance

- **WHEN** the contrast of each text color is calculated on the page with the light at its limit, for the surplus, deficit, and neutral moods, in light and dark appearance
- **THEN** the lowest value is 4.5 to 1 or more

#### Scenario: Bright color against the page

- **WHEN** the luminance of the bright color of each mood is calculated with each channel held at the white of the display
- **THEN** it is higher than the luminance of the page behind the curtain

### Requirement: Light optics follow the settings of the light

The curtain on the Overview root SHALL move only while the root is on screen, the scene is active, no sheet is above it, Reduce Motion is off, Low Power Mode is off, and the thermal state is below serious, and it SHALL continue from the same frame after a stop. With Reduce Transparency or Increase Contrast, the Overview root SHALL show the calm aurora of that setting in its hero zone, in place of the curtain.

#### Scenario: Reduce Motion

- **WHEN** Reduce Motion is on and the Overview root is shown
- **THEN** the curtain is still, and no new frame is drawn for it

#### Scenario: Sheet above the Overview root

- **WHEN** the person opens a sheet above the Overview root and then closes it
- **THEN** the curtain stays visible and still under the sheet, and it continues from the same frame when the sheet closes

#### Scenario: Reduce Transparency

- **WHEN** Reduce Transparency is on and the Overview root is shown
- **THEN** the hero zone shows the calm aurora of that setting, with no curtain

#### Scenario: Increase Contrast

- **WHEN** Increase Contrast is on and the Overview root is shown
- **THEN** each card is the opaque card of Increase Contrast with its plain edge, and the hero zone shows the aurora at the strength of that setting

#### Scenario: Serious thermal state

- **WHEN** the thermal state of the device is serious and the Overview root is shown
- **THEN** the curtain is still, and it moves again when the thermal state goes below serious

### Requirement: Light optics stay in place during a scroll

While the person scrolls the Overview root, the curtain SHALL stay in place on the screen, and the speed of the scroll SHALL NOT move it or change its form. The scroll SHALL change only the strength of the light, which goes to none while the lead scrolls away.

#### Scenario: Scroll

- **WHEN** the person scrolls the Overview root up and down
- **THEN** the folds of the curtain do not move to a side, and they are where they are with no scroll

### Requirement: Light optics stay on the Overview root

The light optics SHALL apply to the Overview root in a compact width only. The Overview root in a regular width SHALL show the calm aurora of the mood in its hero zone. A pushed page, each other root, and a sheet SHALL show no light.

#### Scenario: Push from the Overview root

- **WHEN** the person opens a detail page from the Overview root
- **THEN** the detail page is the neutral page, with no curtain and no aurora

#### Scenario: Sheet from the Overview root

- **WHEN** the person opens a sheet from the Overview root
- **THEN** a card in the sheet has the card surface of the sheet, and a hold on it sends no ring

#### Scenario: Regular width

- **WHEN** the Overview root is shown in a regular width, as on an iPad at its full size
- **THEN** its hero zone shows the aurora of the mood, with no curtain

### Requirement: Page light stops in a hot device

The loop of the light of the Overview root SHALL stop while the thermal state of the device is serious or critical. The light SHALL stay visible and still in that state, and it SHALL continue from the same frame when the thermal state goes below serious.

#### Scenario: Serious thermal state

- **WHEN** the thermal state of the device becomes serious while the Overview root is shown
- **THEN** the light stays visible and still, and no new frame is drawn for it

#### Scenario: Device cools

- **WHEN** the thermal state goes from serious to fair while the screen is shown
- **THEN** the light moves again from the frame at which it stopped

### Requirement: Tilt band of the Overview hero threads

While the light of the Overview root moves, a tilt of the device to a side SHALL move one highlight band across the thread bundle of the Overview hero. The band SHALL change a thread by 25 % at most. With no tilt, with Reduce Motion, or with Increase Contrast the hero SHALL have no band.

#### Scenario: Tilt to a side

- **WHEN** the person tilts the device to a side while the Overview root is shown with the light optics
- **THEN** one band of light moves across the threads of the hero to the side of the tilt

#### Scenario: No tilt

- **WHEN** the device has no tilt from its neutral position
- **THEN** the threads of the hero have no band

### Requirement: Switch for the tilt and touch effects

Settings SHALL have one switch, Tilt and touch effects, in the Appearance group below the Haptics switch. It SHALL be on by default, and it SHALL keep its value for the device after a restart of the app. While the switch is off, the tilt response, the touch response, and the read of the device motion sensor SHALL stop, and the light SHALL continue to move.

#### Scenario: First launch

- **WHEN** the person opens the Appearance page of Settings for the first time
- **THEN** the Tilt and touch effects switch is below the Haptics switch, and it is on

#### Scenario: Switch off

- **WHEN** the person turns the switch off and goes back to the Overview root
- **THEN** a tilt of the device and a hold on a card do not change the light, the motion sensor is not read, and the curtain continues to move

#### Scenario: Switch on again

- **WHEN** the person turns the switch on again and goes back to the Overview root
- **THEN** a tilt of the device moves the light, and a hold on a card sends a ring

#### Scenario: Restart

- **WHEN** the person turns the switch off and starts the app again
- **THEN** the switch is off
