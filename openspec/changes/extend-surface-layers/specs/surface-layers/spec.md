# Spec Delta

## MODIFIED Requirements

### Requirement: Liquid Glass on floating elements

An element that floats above content SHALL use Liquid Glass and SHALL NOT use a system material fill. The elements are the record undo banner, the budget undo banner, the floating card and the pin labels of the Places report, the edge bars, and the space name. The text, actions, identifiers, and timing of an element SHALL NOT change when its surface changes to glass.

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

#### Scenario: Space name

- **WHEN** a root shows the space name below its title
- **THEN** the space name is a Liquid Glass capsule that opens the same menu as before

#### Scenario: Reduce Transparency on glass

- **WHEN** Reduce Transparency is on and a floating element is shown
- **THEN** the element follows the system form of Liquid Glass and its text stays legible

## ADDED Requirements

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

A sheet SHALL keep the system sheet background and SHALL show no light. Its form and list sections SHALL use the veil. A sheet SHALL have at most one Liquid Glass element: one primary action with the system glass button style, docked at the bottom. An edge bar in a sheet SHALL be that one action.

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

- **WHEN** a floating element shows one line, such as the space name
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
- **THEN** one aurora continues behind both columns with no edge between them
- **AND** the content of both columns is on the veil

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
