# Thinking Orbs engine for HTML mockups

This directory contains the unmodified React-free engine chunk from
[`thinking-orbs` 0.3.2](https://www.npmjs.com/package/thinking-orbs/v/0.3.2).
It is used only by offline design artifacts. The iOS app uses VeyrandiUI's
independent SwiftUI implementation.

- Author: Jakub Antalik; [MIT license](LICENSE).
- [Source at npm release revision](https://github.com/Jakubantalik/Libraries.dev/tree/5e7afad5fc8f3661e0bf0b4cd3f87de482ffcf16/packages/thinking-orbs).
- npm archive: `https://registry.npmjs.org/thinking-orbs/-/thinking-orbs-0.3.2.tgz`.
- Archive integrity: `sha512-QZFeBaPEzqhjiZoXy961EvDgaXk2WgXacF3Rbz+Sj5IfzDzBvTC86vdREUHniBffYibJFKSwbfllxLUdI/Xv6g==`.
- Archive source file: `package/dist/index-Rl6_4MTr.cjs`; renamed to `engine.cjs`.
- [Engine SHA-256](engine.sha256) is checked by the mockup tests.
- Retrieved and archive integrity verified on 2026-10-08. The current repository
  revision inspected was `b7f44b8744f4e09ff088d824719636a513110e2a`; this is distinct
  from the npm release revision above.

The engine has no React or DOM dependency. The Canvas adapter is
`docs/design/mockups/thinking-orbs-player.js`. Run
`python3 tools/embed-thinking-orbs.py --write` after an authorized source update.
Without `--write`, the command checks that the embedded engine, full license,
and adapter match their source files. No CDN or runtime fetch is used.
