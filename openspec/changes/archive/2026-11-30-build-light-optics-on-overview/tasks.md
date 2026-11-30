# Tasks

## 1. Light optics in the release build

- [x] 1.1 Remove the DEBUG condition from the light, the recipe, the responses, and the math; keep the gallery, its launch arguments, and the Core Motion reader in DEBUG
- [x] 1.2 Give the light the loop clock of `LumenLoop` and window coordinates

## 2. Overview root

- [x] 2.1 `LumenPageBackdrop` draws the optics for the Overview root and puts the light in the environment; each other page and each sheet surface removes it
- [x] 2.2 `lumenCard` draws the optical pane when the light is in the environment, with the cross-fade of a mood change
- [x] 2.3 The light stays in place during a scroll (the lean of the folds with the scroll speed was built, rejected by the owner, and removed)
- [x] 2.4 The curtain changes to the colors of a new mood in a cross-fade (the page color hid the curtain that goes out; the curtain now stays above the page color)

## 3. Cost of a frame

- [x] 3.1 Make the card shader cheaper: no fold noise where frost removes the rays (a card in two views at two sizes was measured and is not used)
- [x] 3.3 Read the values of the light that depend only on the page width from a table that Swift calculates one time for a frame
- [x] 3.2 Record a scroll trace of the Overview root on the device and compare it with the current look
- [x] 3.4 Draw the light of a card only while the card is in the viewport of its scroll view or near it

## 4. Checks

- [x] 4.1 The contrast tests of the optical veil run in each configuration, and a test covers the bright color with the selected values
- [x] 4.2 Capture the Overview root on the device in light and dark appearance, with Reduce Transparency, and with a pushed page and a sheet
- [x] 4.3 Lint, the release string check, and the targeted tests pass

## 5. Documents

- [x] 5.1 The Lumen foundation, DESIGN.md, sections 9, 10, and 15, the root guide, and the research record state that the light optics are built on the Overview root
