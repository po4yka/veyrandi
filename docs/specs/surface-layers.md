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
This capability defines the three surface layers of a screen: the light behind the page, the translucent veil for content, and Liquid Glass for controls and floating elements. It states where each layer appears, the contrast that text keeps on it, and its behavior with the system accessibility settings.

## Requirements

### Requirement: Veil content surface

On a root screen, a content card and a list section SHALL use the veil: a translucent surface through which the aurora behind the page is visible. A veil SHALL have no shadow. A veil SHALL NOT contain a second veil.

#### Scenario: Aurora shows through a card

- **WHEN** an Overview card is above the aurora in light or dark appearance
- **THEN** the color of the aurora behind the card changes the color of the card surface

#### Scenario: Root list section

- **WHEN** the Transactions, Planning, Capital, or Analytics root shows a list section
- **THEN** the section surface is the veil and not an opaque system row background

#### Scenario: No shadow

- **WHEN** a veil is shown in light appearance
- **THEN** no shadow is drawn around it

### Requirement: Text contrast on the veil

Text on a veil SHALL keep a contrast of 4.5 to 1 or more against the veil over each mix of the aurora colors at their full limits, in light and dark appearance. This floor SHALL apply to the secondary ink, the palette tint, and the status text colors.

#### Scenario: Each mood and appearance

- **WHEN** the contrast of each of these text colors is calculated on the veil over each mix of the surplus, deficit, and neutral moods, in light and dark appearance
- **THEN** the lowest value is 4.5 to 1 or more

#### Scenario: A value below the floor

- **WHEN** a veil opacity, an aurora limit, or a text color is changed so that one pair is below 4.5 to 1
- **THEN** the contrast check fails and names the pair

### Requirement: Opaque veil with accessibility settings

With Reduce Transparency or Increase Contrast, a veil SHALL be the opaque card color, so that the aurora does not show through it.

#### Scenario: Reduce Transparency

- **WHEN** Reduce Transparency is on and a card is above the aurora
- **THEN** the card surface is the opaque card color in each place

#### Scenario: Increase Contrast

- **WHEN** Increase Contrast is on and a card is above the aurora
- **THEN** the card surface is the opaque card color of Increase Contrast, with its plain edge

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

### Requirement: Light and veil on a pushed page

A pushed page SHALL show the neutral light behind its content, and its cards, form sections, and list sections SHALL use the veil. The Settings cover SHALL follow the same rule as a pushed page. A pushed page SHALL NOT show the mood of the month.

#### Scenario: Detail page

- **WHEN** the person opens a transaction, an account, a budget, or a goal from a root
- **THEN** the page shows the neutral light, and each section surface is the veil

#### Scenario: Form on a pushed page

- **WHEN** a pushed page shows a form or a list
- **THEN** each section has the same veil as a list section of a root

#### Scenario: Settings cover

- **WHEN** the person opens Settings
- **THEN** the cover shows the neutral light, and its sections use the veil

### Requirement: Sheet surfaces

A sheet SHALL keep the system sheet background and SHALL show no light. In dark appearance, a translucent layer of the page color MAY cover the ground of a sheet where its text needs the contrast. Its form and list sections SHALL use the veil. A sheet SHALL have at most one Liquid Glass element: one primary action with the system glass button style, docked at the bottom. An edge bar in a sheet SHALL be that one action.

#### Scenario: Sheet with a form

- **WHEN** a sheet shows a form
- **THEN** the sheet background is the system sheet background with no aurora
- **AND** each form section surface is the veil

#### Scenario: One glass action

- **WHEN** a sheet shows its primary action docked at the bottom
- **THEN** that action is the only Liquid Glass element in the sheet

#### Scenario: Second glass element

- **WHEN** the lint check runs on a sheet that has a custom glass panel or a second glass action
- **THEN** the check or the design review reports it as a finding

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

A graphic mark on the open page, on a card, or on a veil over the aurora SHALL keep a contrast of 3 to 1 or more, in light and dark appearance. The marks are the chart ink, the neutral chart color, each category color, the track, and the category tile mix. Text on the open page and on a card SHALL keep 4.5 to 1 or more, as text on a veil does. A mark that is below its floor SHALL get a new color; the floor SHALL NOT be lowered.

#### Scenario: Each mark and mood

- **WHEN** the contrast of each graphic mark is calculated on the open page, on a card, and on the veil over each mix of the surplus, deficit, and neutral moods, in light and dark appearance
- **THEN** the lowest value is 3 to 1 or more

#### Scenario: Text on the open page

- **WHEN** the contrast of the secondary ink, the palette tint, and the status text colors is calculated on the open page over each aurora mix
- **THEN** the lowest value is 4.5 to 1 or more

#### Scenario: A mark below the floor

- **WHEN** a category color, a veil opacity, or an aurora limit is changed so that one mark is below 3 to 1
- **THEN** the contrast check fails and names the pair

### Requirement: Increase Contrast on the light

With Increase Contrast, text SHALL keep a contrast of 7 to 1 or more on each surface, also on the open page above the aurora. The aurora SHALL weaken as much as this floor needs, down to no aurora.

#### Scenario: Text on the open page

- **WHEN** Increase Contrast is on and the contrast of each text color is calculated on the open page over each aurora mix, in light and dark appearance
- **THEN** the lowest value is 7 to 1 or more

#### Scenario: Aurora strength changed

- **WHEN** the aurora strength for Increase Contrast is raised so that one text pair is below 7 to 1
- **THEN** the contrast check fails and names the pair

### Requirement: Charts on the veil

A chart SHALL stay on its veil. A gap between chart marks SHALL be transparent and SHALL NOT be filled with a surface color. The category tile mix and the track contrast SHALL be calculated from the opaque card color.

#### Scenario: Split column

- **WHEN** a column of Over time is split into category parts on a veil above the aurora
- **THEN** the veil shows through each gap between the parts

#### Scenario: Tile mix

- **WHEN** a category tile color is calculated for a card on a veil
- **THEN** the mix uses the opaque card color and not the translucent veil color

### Requirement: Surfaces in an iPad window

An iPad window SHALL show one light that does not break between its columns. The navigation sidebar SHALL be system glass, and its rows SHALL have no veil. The list column and the detail pane SHALL put content on the veil. A popover SHALL stay a system popover.

#### Scenario: Two columns

- **WHEN** an iPad window shows a list column and a detail pane
- **THEN** one aurora continues behind both columns, and no column draws an aurora of its own
- **AND** the content of both columns is on the veil
- **AND** the system glass of the split view behind the list column stays, also where it makes a soft edge at the column divider

#### Scenario: Navigation sidebar

- **WHEN** the navigation sidebar is shown
- **THEN** its rows have no veil and the sidebar surface is the system glass

#### Scenario: Popover

- **WHEN** a control opens a popover
- **THEN** the popover has the system popover surface, with no aurora and no custom glass

### Requirement: Layers in dark appearance

Dark appearance SHALL have the same three layers as light appearance: the aurora behind the page, the veil for content, and Liquid Glass for controls and floating elements.

#### Scenario: Root in dark appearance

- **WHEN** a root is shown in dark appearance
- **THEN** the aurora shows behind the page, and the cards and list sections use the veil

### Requirement: Whole-screen states on the open page

An empty state or an error that replaces the content of a whole screen SHALL sit on the open page with no veil. An empty state of one block SHALL stay inside the veil of that block.

#### Scenario: Empty root

- **WHEN** a root has no record to show and shows its empty state in place of the content
- **THEN** the empty state is on the open page above the light, with no card surface

#### Scenario: Empty block

- **WHEN** one card of a page has nothing to show and the other cards have content
- **THEN** the empty message is inside the veil of that card

### Requirement: Tilt response of the light optics

While the light of the Overview root moves, a tilt of the device SHALL shift the page light by a small distance, SHALL lean the sheen of each card rim to the side of the tilt, and SHALL move one wide band of the color of the curtain across the front of each card. With no tilt a card SHALL have no band. The way the person holds the device SHALL become the neutral position in some seconds. The directions of a tilt SHALL be those of the interface in each orientation of it.

#### Scenario: Tilt to a side

- **WHEN** the person tilts the device to a side while the Overview root is shown with the light optics
- **THEN** the page light shifts by 16 points at most, and a band of light moves across each card

#### Scenario: Device held still

- **WHEN** the person holds the device still at an angle for some seconds
- **THEN** the light returns to its place, and the cards show no band

#### Scenario: Landscape orientation

- **WHEN** the interface is in a landscape orientation with the light optics, and the person tilts the device to the right side of the screen
- **THEN** the page light and the band of each card move as they do for a tilt to the right side in the portrait orientation

### Requirement: Touch response of the light optics

A press on a card of the Overview root with the light optics SHALL send one ring of light from the point of the press through the page light and the cards, which fades in about two seconds. The ring SHALL start when the finger has stayed on the card for about a tenth of a second with no move. A scroll that starts on a card SHALL NOT send a ring, and the press SHALL keep the action of the card. The response SHALL add no haptic.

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

In a compact width, the Overview root SHALL draw its page light as an aurora in the colors of the mood of the month: a soft glow that fills the sky, and bands with a clear lower edge and a fine ray texture, with no single streaks. In light appearance the page SHALL be a little darker than the page color, and the part of a band above its lower edge SHALL be brighter than white on a display with the range. In dark appearance the aurora SHALL be a tint only.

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

### Requirement: Optical veil on the Overview root

A card on the Overview root SHALL show the light as a slab of frosted glass: its edge SHALL bend the light that is behind the card, and its top edge SHALL take the light of the curtain, which fades with the depth in the card. The optical veil SHALL have no shadow, SHALL NOT be Liquid Glass, and SHALL NOT contain a second veil.

#### Scenario: Card below the curtain

- **WHEN** a card on the Overview root is below the lower edge of the curtain
- **THEN** the top of the card shows a tint in the color of the curtain that fades down the card

#### Scenario: Card scrolls under the curtain

- **WHEN** the person scrolls a card under the curtain
- **THEN** the edge of the card shows the light behind it, moved by the bend of the edge

#### Scenario: No shadow

- **WHEN** an optical veil is shown in light appearance
- **THEN** no shadow is drawn around it

### Requirement: Text contrast on the optical veil

Text on the Overview root SHALL keep a contrast of 4.5 to 1 or more on the page under the curtain and on the optical veil, for the secondary ink, the palette tint, and the status text colors, in each mood and in light and dark appearance. The limits of the light SHALL come from a calculation with those text colors. In light appearance the color that is brighter than white SHALL be lighter than the page behind it, also when a display shows it as white.

#### Scenario: Each mood and appearance

- **WHEN** the contrast of each text color is calculated on the page and on the optical veil with the light at its limit, for the surplus, deficit, and neutral moods, in light and dark appearance
- **THEN** the lowest value is 4.5 to 1 or more

#### Scenario: Bright color against the page

- **WHEN** the luminance of the bright color of each mood is calculated with each channel held at the white of the display
- **THEN** it is higher than the luminance of the page behind the curtain

### Requirement: Light optics follow the settings of the light

The curtain on the Overview root SHALL move only while the root is on screen, the scene is active, no sheet is above it, Reduce Motion is off, Low Power Mode is off, and the thermal state is below serious, and it SHALL continue from the same frame after a stop. With Reduce Transparency or Increase Contrast, the Overview root SHALL show the opaque card and the calm aurora that each other screen shows with that setting.

#### Scenario: Reduce Motion

- **WHEN** Reduce Motion is on and the Overview root is shown
- **THEN** the curtain is still, and no new frame is drawn for it

#### Scenario: Sheet above the Overview root

- **WHEN** the person opens a sheet above the Overview root and then closes it
- **THEN** the curtain stays visible and still under the sheet, and it continues from the same frame when the sheet closes

#### Scenario: Reduce Transparency

- **WHEN** Reduce Transparency is on and the Overview root is shown
- **THEN** each card is the opaque card color, and the page shows the calm aurora of that setting

#### Scenario: Increase Contrast

- **WHEN** Increase Contrast is on and the Overview root is shown
- **THEN** each card is the opaque card of Increase Contrast with its plain edge

#### Scenario: Serious thermal state

- **WHEN** the thermal state of the device is serious and the Overview root is shown
- **THEN** the curtain and the light in each card are still, and they move again when the thermal state goes below serious

### Requirement: Light optics stay in place during a scroll

While the person scrolls the Overview root, the curtain SHALL stay in place on the screen, and the speed of the scroll SHALL NOT move it or change its form. A card SHALL change with its position under the curtain only.

#### Scenario: Scroll

- **WHEN** the person scrolls the Overview root up and down
- **THEN** the folds of the curtain do not move to a side, and they are where they are with no scroll

#### Scenario: Card under the curtain

- **WHEN** a card moves under the curtain during a scroll
- **THEN** the light in the card follows the position of the card, with no change from the speed of the scroll

### Requirement: Light optics stay on the Overview root

The light optics SHALL apply to the Overview root in a compact width only. A pushed page, each other root, a sheet, and the Overview root in a regular width SHALL keep the aurora and the veil that they have without the light optics.

#### Scenario: Push from the Overview root

- **WHEN** the person opens a detail page from the Overview root
- **THEN** the detail page shows the neutral aurora and the veil, with no curtain and no optical veil

#### Scenario: Sheet from the Overview root

- **WHEN** the person opens a sheet from the Overview root
- **THEN** a card in the sheet has the sheet surface, with no optical veil

#### Scenario: Regular width

- **WHEN** the Overview root is shown in a regular width, as on an iPad at its full size
- **THEN** it shows the aurora of the mood and the veil, with no curtain and no optical veil

#### Scenario: Another root

- **WHEN** the person opens the Transactions root
- **THEN** it shows the neutral aurora and the veil

### Requirement: Page light stops in a hot device

The loop of the page light SHALL stop on each screen while the thermal state of the device is serious or critical. The light SHALL stay visible and still in that state, and it SHALL continue from the same frame when the thermal state goes below serious.

#### Scenario: Serious thermal state

- **WHEN** the thermal state of the device becomes serious while a screen with the page light is shown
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
