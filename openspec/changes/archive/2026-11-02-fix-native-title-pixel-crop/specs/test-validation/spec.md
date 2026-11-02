## ADDED Requirements

### Requirement: Native title recognition uses only the measured native pixels

The native rendered-title check SHALL recognize only the already measured visible title region in the actual capture raster. It SHALL retain original PNG and AX evidence, explicitly label any derived crop, preserve native image orientation and compare the recognized full phrase exactly under the existing reading policy.

#### Scenario: Actual raster differs from the projected AX grid

- **WHEN** the title AX grid projects571x127 pixels but its actual native CGImage contains570x126 pixels
- **THEN** the existing normalized visible region maps through actual raster dimensions to a contained integral raw crop
- **AND** only complete pixels inside that region are passed to Vision, with no implicit rectangle expansion, resampling or text repair

#### Scenario: Cardinal captures preserve their native orientation

- **WHEN** an original capture reports up, down, left or right orientation
- **THEN** normalized display geometry maps to the corresponding raw-pixel rectangle
- **AND** Vision receives that cropped CGImage with the same native orientation without rotating the raster
- **AND** a whole-capture region retains every original pixel in each supported pose

#### Scenario: Invalid or overflowing recognition geometry fails closed

- **WHEN** a region is empty, nonfinite, outside the unit bounds, smaller than a complete pixel, or uses unsupported orientation or invalid raster dimensions
- **THEN** it cannot receive a cropped recognition input or passing title credit
- **AND** a real one-pixel exclusion or overflow remains observable without extra tolerance or clamping

#### Scenario: Original whole-phrase and canvas gates remain strict

- **WHEN** the derived title crop is recognized
- **THEN** the existing exact full-phrase comparison still rejects an extra bullet, missing letters, truncation or a changed word
- **AND** no expected phrase, custom words, filtering or font/pose changes alter recognition input or acceptance
- **AND** original opacity, appearance floors, captures and native geometry assertions remain required
