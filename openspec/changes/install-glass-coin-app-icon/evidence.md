## Checks

- `./tools/openspec.sh validate install-glass-coin-app-icon --strict --no-interactive`: the change is valid. `./tools/check-specs.sh`: exit 0 (61 items and 337 archived items, 0 blocking issues).
- `mise exec -- python3 tools/verify-project.py`: "Xcode project matches project.yml." `rg VeyrandiNorn04` outside `openspec/`: no match.
- `ictool App/VeyrandiCoin.icon --export-image --platform iOS --rendition <Default|Dark|ClearLight|ClearDark|TintedLight|TintedDark> --width 1024 --height 1024 --scale 1`: exit 0 for each of the six. Each export shows the coin, the dollar sign, and the threads. The macOS default export: exit 0, the same artwork. Files: `.local-output/app-icon/`.
- Mac build, the local command of `README.md` (scheme `VeyrandiMac`, `config/MacLocal.entitlements`, ad hoc signing): `** BUILD SUCCEEDED **`. `Veyrandi.app/Contents/Resources/VeyrandiCoin.icns` shows the coin artwork. Log: `.local-output/mac-build.log`.
- iOS Simulator build, `build-gate -- ./tools/build.sh`: passed, with the condition in Gaps. Log: `.local-output/build.log`.
- `xcrun simctl install` on the iPhone 18 Pro Max Simulator (iOS 27.0): the installed `Info.plist` has `CFBundleIconName` `VeyrandiCoin`. `xcrun assetutil --info Assets.car`: 43 entries, all of the `VeyrandiCoin` document (the four layer groups in the light, dark, and tintable appearances, and the twelve vector layers); no entry of the former artwork. The fallback image `VeyrandiCoin60x60@2x.png` shows the coin, the sign, and the threads.
- `mise exec -- python3 tools/run-python-tests.py`: 585 tests, 0 failed workers. `python3 -m unittest tools.tests.test_repository_rules`: 8 tests, OK.
- `git diff --check`: no output.
- Five independent reviewers compared the final artwork with the draft before the last fixes in the six appearances and at 180, 120, 87, and 60 px: four of five prefer the final artwork, one sees them as equal; all five state "near, small faults". After that review the mask of the threads behind the coin went from full to partial, because four reviewers saw the clear face as flat. Three more reviewers compared the two states: two prefer the partial mask at full size, one sees no difference at 120, 87, and 60 px, and all three state that no thread crosses the sign at its brightness.

## Scenarios

- "Install the application", "Inspect the installed artwork": the `ictool` exports and the asset list of the installed bundle.
- "Replace the selected artwork": the application target holds one icon document, `App/VeyrandiCoin.icon`; the installed bundle has no entry of the former artwork.
- "Customize the Home Screen": the six `ictool` exports only. See Gaps.

## Gaps

- `origin/main` at `e8a6a0105` does not compile for iOS: `Sources/VeyrandiUI/Sync/NativeSyncSettings.swift` has a switch that is not exhaustive, and `App/NativeSyncComposition.swift` has a type that does not conform to `NativeSyncTransport`. Pull request 81 holds both fixes. The iOS build of this check ran with those two files taken from the branch of pull request 81, in the working tree only; this change does not commit them.
- No observation of the icon on a Home Screen (task 1.6). The session had no access to the Simulator screen controls, and the first Home Screen page does not show the app. No physical device check ran.
- In the tinted dark appearance the sign is close to the tone of the coin face at 60 px. The clear and the tinted appearances share one layer set, so a stronger sign there is louder in the clear appearances.
- No iOS test lane ran. The change has no Swift code.
