# Proposal

## Why

The user requested the Effective HTML skill collection in this repository.
Both agent runtimes need the same tracked instructions and resources.

## What Changes

- Install all six skills from a fixed upstream Git revision.
- Keep each upstream skill, reference, and agent metadata file unchanged.
- Add the upstream MIT license to each installed folder and record file hashes.
- Document HTML artifact use and the existing native app boundaries.

## Capabilities

No app or canonical specification behavior changes. Use `skip_specs: true`.

## Impact

Shared skills, their lock file, the inventory document, and installation evidence.
No app dependency, runtime plugin, or global tool installation is required.
