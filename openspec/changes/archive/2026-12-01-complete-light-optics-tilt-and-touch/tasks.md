# Tasks

## 1. Switch

- [x] 1.1 The device preferences hold the switch, on by default, and the responses object starts no reader and takes no touch while it is off
- [x] 1.2 The Appearance group of Settings has the "Tilt and touch effects" switch below Haptics, in English and Russian

## 2. Orientation

- [x] 2.1 The reader gives the interface orientation with each sample, and the responses turn gravity to the axes of the interface

## 3. Hero band

- [x] 3.1 A DEBUG launch argument holds a fixed tilt on the Overview root

## 4. Checks

- [x] 4.1 Unit tests cover the turn of gravity for each orientation, the switch of the responses object, and the default of the preference
- [x] 4.2 A UI test covers the switch row: its place, its text, and a change of its value
- [x] 4.3 On the Simulator with a held tilt: the hero threads and a card show the band, and the switch removes it; a hold on a card sends a ring only while the switch is on; a scroll that starts on a card still scrolls the page
- [x] 4.4 Lint, the spec check, and the release check pass
- [x] 4.5 A privacy review of the motion read and an independent review of the patch

## 5. Documents

- [x] 5.1 The Lumen foundation, sections 9, 10, 12, and 15, the decision log, the research record, ADR 0019, and the testing guide state what is built and list the checks that need the device
