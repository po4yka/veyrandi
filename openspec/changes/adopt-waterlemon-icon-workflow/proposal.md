# Proposal

## Why

The Waterlemon archive contains useful style directions, but its repeated prompts
and global latest-image exporter do not fit Veyrandi or safely identify outputs.
The owner approved a repository-local adaptation and Harbor with sparse stickers.

## What Changes

- Add the discoverable `ios-app-icons` skill with all 24 adapted style references and two modes:
  illustration and app icon.
- Export explicit PNG inputs with validated dimensions, alpha, unique output
  directories, small previews, and technical manifests.
- Add an archive source to skill integrity validation.
- Adopt Harbor and restrained sticker presentation in the design contract.
- Document and exercise native Icon Composer 27, including iOS 26 previews.
- Discover application identity before generation; generate, compare, shortlist,
  and refine distinct concepts with observed evidence.
- Restore distinct material directions to all 24 app-icon profiles while keeping
  in-app illustrations flat and native effects separate from authored artwork.
- Correct the observed concept trial: carry visual references into generation,
  test distinct graphic constructions before finish, compare complete tiles and
  valid silhouettes, and reject weak batches before local refinement.
- Require an explicit app-icon export style so technical metadata does not
  silently assign the Nimble profile to unrelated artwork.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `development-workflow`: project icon generation, export, and source integrity.

## Impact

Shared skills, Python development tooling and tests, skill lock, and design
documentation. No production dependency, application source, deployment target,
production artwork, or publication change. The design index and mockups receive
only the Harbor and sticker status text and defaults, so they agree with DESIGN.md.
Other HTML mockup implementation stays in the existing checkout and is excluded
from this skill pull request. Preserve current edits.
