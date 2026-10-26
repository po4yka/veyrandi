# Design

## Context

Closed reader `.local-output/account-goal-native-page-four/outcome.json`, SHA256028743be4b7157b8131151c6a57f778612886ceb142c038379def7c64fcc5b50, retains the Account largest failure after its original Next Page action. Original case2 PNG96A18ED2-2FFD-4304-906B-8DA201815AB9 and AX4A277B24-E553-463C-90CD-DB8588F41F3E show a visible Select All Button(16,345.7,370,126) under one expanded CollectionView(16,209.7,370,874). Window is(0,0,402,874), keyboard begins590 and input assistant546. Final AX995D735B-93B8-4C7B-976D-9EFECA078A16 retains the Button. The collection backing frame extends below the window; its complete target Button does not.

## Decisions and scenarios

WHEN the original inline Select All MenuItem exists, THEN retain that target and original10-second wait. Do not page or substitute another action.

WHEN the inline target is absent, THEN use the existing uniquely owned Next Page action exactly once. Wait at most the same original10 seconds for the exact-label Select All Button. Require one app-wide Button, one window containing it, one CollectionView containing it, and one matching Button in both window and collection. Bind the action to that collection child; app-wide lookup proves uniqueness only. All copies must have equal frames and identifiers.

WHEN the expanded target is bound, THEN require finite positive window, collection, Button and keyboard geometry; a unique present keyboard; a complete Button within both window and collection; at least44points in both dimensions; enabled/hittable Button; and Button bottom no lower than the keyboard and any visible input assistant. The oversized backing CollectionView is not required to fit wholly inside the window. Retain original full PNG/AX plus measured counts/frames before the one Select All activation.

WHEN any owner, duplicate, geometry, keyboard or action precondition fails, THEN record failure and stop before replacement. No alternative action, extra page, retap, timeout increase, binding clearing or type/backspace shortcut is allowed. Raw450.25, original Done/Save, both poses and financial/relaunch assertions remain unchanged.

## Validation and limits

The observed public Account method supplies the fixture RED; production TDD does not apply because production is unchanged. Strict validation precedes this test edit. Scoped format/lint/diff can qualify source preparation only. Both complete original Account methods and exact strict inventory/SDK/emitter/source/product/config/signature/owned-cleanup gates must qualify before native GREEN is claimed. Goal and other contributors' files remain outside ownership.
