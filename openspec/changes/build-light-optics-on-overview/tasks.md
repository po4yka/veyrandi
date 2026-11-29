# Tasks

## 1. Light optics in the release build

- [ ] 1.1 Remove the DEBUG condition from the light, the recipe, the responses, and the math; keep the gallery, its launch arguments, and the Core Motion reader in DEBUG
- [ ] 1.2 Give the light the loop clock of `LumenLoop` and window coordinates

## 2. Overview root

- [ ] 2.1 `LumenPageBackdrop` draws the optics for the Overview root and puts the light in the environment; each other page and each sheet surface removes it
- [ ] 2.2 `lumenCard` draws the optical pane when the light is in the environment, with the cross-fade of a mood change
- [ ] 2.3 The scroll of the Overview root makes the folds lean

## 3. Cost of a frame

- [ ] 3.1 The card shader draws the inside at one half of the size and the bevel band at the full size
- [ ] 3.2 Record a scroll trace of the Overview root on the device and compare it with the current look

## 4. Checks

- [ ] 4.1 The contrast tests of the optical veil run in each configuration, and a test covers the bright color with the selected values
- [ ] 4.2 Capture the Overview root on the device in light and dark appearance, with Reduce Transparency, and with a pushed page and a sheet
- [ ] 4.3 Lint, the release string check, and the targeted tests pass

## 5. Documents

- [ ] 5.1 The Lumen foundation, DESIGN.md, sections 9, 10, and 15, the root guide, and the research record state that the light optics are built on the Overview root
