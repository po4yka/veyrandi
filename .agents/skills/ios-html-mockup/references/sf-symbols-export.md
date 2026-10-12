# SF Symbols export for HTML mock-ups

SF Symbols artwork belongs to Apple. The SF Symbols license permits symbols in mock-ups of
apps for Apple platforms; it does not permit separate redistribution. Ask the owner to install
the SF Symbols app and accept its license before an export. Do not accept a license for the
owner, and do not download Apple design resources without that approval.

## Source

Take outlines from the font inside the installed app,
`/Applications/SF Symbols.app/Contents/Resources/Fonts/SFSymbolsFallback.otf`. Its name table
is not readable, so use a rendered silhouette of each requested name only as a lookup key,
then export the matching glyph from the app font. Do not read the operating system's symbol
catalog as the artwork source.

## Steps

1. Put one symbol name per line in a text file. Check each name in
   `Contents/Resources/Metadata/name_availability.plist` of the app. A tab, toolbar, or
   menu symbol must have a year of 2025 or earlier (iOS 26.0); see
   [visual system](visual-system.md#icon-roles).
2. Create a scratch Python environment with `fonttools` and `pillow` in ignored local output.
3. Render the lookup keys:
   `swift scripts/render-symbol-keys.swift <key-dir> $(cat names.txt)`
4. Match and export:
   `python scripts/export-sf-symbols.py --keys <key-dir> --out <symbols.json> --sheet <check.html>`
5. Open the check sheet. Each row shows the key and the exported glyph. Inspect every row,
   including rows marked REVIEW. For a wrong match, pass `--override name=uniXXXXXX.medium`
   with a candidate from the sheet, or choose another symbol. Composite symbols with badges
   do not match a single glyph; prefer a base symbol.
6. Embed only the used outlines in the page, with a notice in the source and the credits
   panel. Keep the JSON, keys, and sheet in ignored local output.

Output format: `{ "name": [width_em, height_em, descent_em, view_w, view_h, "path"] }`, with
em values relative to the font's units per em, so symbols scale with text like `Image(systemName:)`.
