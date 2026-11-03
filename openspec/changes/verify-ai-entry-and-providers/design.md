# Design

## Decisions

- Each check records the device or Simulator, the OS, the account kind, the date,
  and the observed result in `evidence.md`.
- Real keys and accounts belong to the owner. No key, code, or response body is
  written to the evidence.
- A failed check opens a separate change with a test that reproduces it.
