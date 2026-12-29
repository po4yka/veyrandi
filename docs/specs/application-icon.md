---
paths:
  - App/VeyrandiCoinBars.icon
  - App/VeyrandiCoinBarsDebug.icon
  - App/VeyrandiCoinBarsBeta.icon
  - App/VeyrandiCoinBarsRC.icon
  - App/VeyrandiSpindle.icon
  - App/NativeAppIconComposition.swift
  - Sources/VeyrandiUI/Preferences/NativeAppIcon.swift
  - Sources/VeyrandiUI/Resources/AppIcons.xcassets
  - project.yml
  - tools/verify-release.sh
---
# application-icon Specification

## Purpose
Define the primary Veyrandi app icon, its alternate icons, and the choice between them, and preserve the identity of each icon in system appearances.

## Requirements

### Requirement: Selected primary icon

The iPhone and iPad application SHALL use one primary app icon that the owner selected. The artwork SHALL be free in subject: it can be an abstract mark, an object, a character, or a combination of elements. It MUST keep one recognizable identity in each native appearance. The application SHALL advertise no alternate icon other than the alternate icons that this specification names.

#### Scenario: Install the application

- **WHEN** a person installs the application on a supported iPhone or iPad
- **THEN** the Home Screen shows the selected primary icon with the Veyrandi label
- **AND** the icon has no missing-artwork placeholder

#### Scenario: Replace the selected artwork

- **WHEN** the owner selects a new artwork, with or without a character
- **THEN** the application target holds one primary icon document with that artwork, and the build variants are drawn again from it
- **AND** the installed application contains the former artwork only when this specification names it as an alternate icon

### Requirement: Native icon appearances

The primary icon and each alternate icon SHALL use native Default, Dark, Clear Light, Clear Dark, Tinted Light, and Tinted Dark rendering. The visible silhouette and source details MUST remain consistent without artificial seams from layer boundaries.

#### Scenario: Customize the Home Screen

- **WHEN** a person switches among the six icon appearances on a supported system
- **THEN** the installed icon retains the selected identity and a complete silhouette
- **AND** no cut or extra highlight from a layer boundary crosses a continuous shape

### Requirement: Readable tonal and optical hierarchy

The collection SHALL preserve recognizable silhouettes and material separation across native appearances. Optical placement SHALL be evaluated at small sizes and remain consistent across appearances.

#### Scenario: Inspect dark tinted symbols

- **WHEN** the selected dark tints render coins, ribbon, and textile
- **THEN** their source shapes remain distinguishable through tonal hierarchy
- **AND** the composition has no clipped foreground detail

### Requirement: Traceable system appearance acceptance

System captures MUST state runtime, device, wallpaper, tint, brightness, and size where applicable. Actual system surfaces and physical-device observations MUST be distinguished from static exports and unverified conditions.

#### Scenario: Review extended appearance evidence

- **WHEN** a reviewer opens the comparison
- **THEN** representative hue, luminance, background, and size observations link to original captures
- **AND** physical acceptance is claimed only for a connected signed iPhone that was actually inspected

#### Scenario: Inspect the physical primary icon across appearances

- **WHEN** the connected signed iPhone shows the current primary icon in Default, Dark, Clear Light, Clear Dark, Tinted Light and Tinted Dark
- **THEN** the review records each observed appearance and representative endpoint, middle and opposite endpoint positions of the lower tint control, without inventing numeric luminance
- **AND** any corrected artwork is checked again in the affected conditions without losing source details
- **AND** only isolated icon crops are published
- **AND** the owner's 2026-10-20 acceptance excludes photographic wallpaper and final restoration verification for this delivery, while the review retains both as unverified

### Requirement: Coin behind glass artwork

The primary icon SHALL show one round coin with a narrow raised rim and no sign, behind three clear vertical glass bars at its right side. Each bar SHALL refract the coin and show the same slice of it. The mark SHALL be blue on the light system field and near white on the dark system field. The icon document SHALL hold one group with a light, a dark, and a monochrome picture.

#### Scenario: Inspect the installed artwork

- **WHEN** the six native appearances are exported from the installed icon document
- **THEN** each export shows the coin and the three glass bars
- **AND** no export shows a sign, a letter, or a digit

#### Scenario: Compare the primary icon with the picked drawing

- **WHEN** the Default and Dark exports at 180 px and at 60 px are set beside the picture that the owner chose from
- **THEN** the coin, the count and the position of the bars, and the colours are those of the picked drawing
- **AND** the permitted differences are only the width of the rim, the place of the slices in the bars, and the smoothness of the edges

### Requirement: Installed icons

The primary icon SHALL be the icon of a new installation of a release build. The iPhone and iPad application SHALL hold one alternate app icon: the spindle. The Mac application SHALL have the primary icon only.

#### Scenario: Inspect the installed icons

- **WHEN** the iPhone and iPad application is built in Release with no icon variant
- **THEN** its bundle holds the primary icon and the spindle, each in the light, the dark, and the tintable appearance
- **AND** the bundle of the Mac application holds the primary icon only

### Requirement: Build variant icons

A build that is not a release SHALL show an icon that differs from the primary icon. The Debug configuration SHALL show the blueprint of the primary icon: white outlines of the coin and the bars on blue graph paper. A beta build SHALL show the same blueprint on orange paper with the badge BETA, and a release candidate SHALL show it on violet paper with the badge RC. A Release build that names no variant SHALL show the primary icon. The rule applies to the iPhone and iPad application and to the Mac application. A variant SHALL replace the primary icon of its build only, and SHALL NOT be an alternate icon.

#### Scenario: Build in Debug

- **WHEN** the iPhone and iPad application or the Mac application is built in Debug
- **THEN** its primary icon is the blue blueprint
- **AND** the iPhone and iPad bundle still holds the spindle as the only alternate icon

#### Scenario: Build a beta or a release candidate

- **WHEN** a Release build gets the setting `VEYRANDI_ICON_VARIANT=Beta` or `VEYRANDI_ICON_VARIANT=RC`
- **THEN** its primary icon is the blueprint with the badge BETA or RC

#### Scenario: Build a release

- **WHEN** a Release build names no variant
- **THEN** its primary icon is the coin behind glass
- **AND** its bundle holds no artwork of a build variant

### Requirement: Icon choice in Settings

Appearance settings SHALL list the primary icon and each alternate icon, each with a preview and a name, and SHALL mark the icon that the system shows for the application. A selection SHALL change the icon through the system. The mark SHALL follow the state of the system and not a stored preference of the application.

#### Scenario: Select the spindle

- **WHEN** a person selects the spindle in Appearance settings
- **THEN** the Home Screen shows the spindle
- **AND** Settings marks that icon as selected, also for an assistive technology

#### Scenario: Return to the primary icon

- **WHEN** a person selects the coin behind glass after the spindle
- **THEN** the Home Screen shows the coin behind the glass bars
- **AND** Settings marks that icon as selected

#### Scenario: Start the application again

- **WHEN** the application starts again after a selection
- **THEN** Settings marks the icon that the Home Screen shows

#### Scenario: The system refuses the change

- **WHEN** the system reports an error for a selection
- **THEN** Settings keeps the mark on the icon that the system shows
- **AND** Settings states that the app icon did not change

#### Scenario: The system does not allow a change

- **WHEN** the system does not let the application change its icon
- **THEN** Appearance settings show no icon choice

### Requirement: Spindle icon

The iPhone and iPad application SHALL offer an alternate app icon that shows a spindle: a short bundle of about ten fine threads that spreads in the middle and gathers again, on the system field. The icon SHALL show no glass body and no other element. Its document SHALL hold one thread group with a light, a dark, and a monochrome drawing.

#### Scenario: Inspect the spindle artwork

- **WHEN** the six native appearances are exported from the spindle icon document
- **THEN** each export shows the bundle of threads, with the three lit threads at the upper right
- **AND** no export shows a glass body, a sign, or another element

#### Scenario: Inspect the threads and their colours

- **WHEN** the Default and Dark exports are inspected
- **THEN** the threads start and fade at different places, the outer threads are violet, and the inner threads are azure
- **AND** the three lit threads end in a small teal head

#### Scenario: Inspect the tinted appearances

- **WHEN** the Tinted Light and Tinted Dark exports are set beside the Default export
- **THEN** the bundle has the same extent, because a fade does not shrink the mark

#### Scenario: Compare with the picked drawing

- **WHEN** the Default and Dark exports at 180 px and at 60 px are set beside the picture that the owner chose from
- **THEN** the silhouette, the thread count, the curve, the colours, and the teal end are those of the picked drawing
- **AND** the permitted differences are only the thread weight, the length and the softness of the fades, the size and the form of the lit end, and the optical centring and scale on the tile
