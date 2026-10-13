## ADDED Requirements

### Requirement: Mockup tab bar follows the native iOS 27 tab bar

The root mockup tab bar SHALL match the native iOS 27 tab bar that the native
probe records: bar size and position, a capsule selection lens wider than its tab,
label weights, symbol size, vertical positions, and glass edge and fill.

#### Scenario: Selected tab

- **WHEN** a reviewer opens a root screen on the iPhone frame
- **THEN** the bar is 62 pt high and 21 pt above the bottom edge
- **AND** the tabs follow their content with equal gaps, and their frames tile the bar
- **AND** the selected tab shows a full-height capsule that fills its frame and reaches about 4.7 pt from the bar edge at the two ends
- **AND** every tab symbol uses its filled variant
- **AND** unselected labels are SF 10 Medium and the selected label is SF 10 Semibold

#### Scenario: Change and press a tab

- **WHEN** a reviewer presses a tab and then selects it with full motion
- **THEN** the capsule shows under the pressed tab and scales up slightly, then travels to the new tab
- **AND** with Reduce Motion the capsule does not scale
