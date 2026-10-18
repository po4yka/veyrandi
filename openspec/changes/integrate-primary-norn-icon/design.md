# Design

## Context

The retained 27 native documents are editable source assets. The app currently has no configured primary icon. Existing unrelated changes share the main checkout.

## Goals / Non-Goals

Use the selected document through the normal Xcode resource and app-icon settings. Preserve the source images and all unrelated changes. Do not add runtime icon switching, alternate icons, signing setup, or new deployment targets.

## Decisions

- Put a byte-identical copy of the corrected native 04 document under App, and select its stem in project.yml. Regenerate the project through verify-project.py.
- Inspect mask ownership at material boundaries before changing native effects. A partition that reassembles exactly can still put skin in a glass textile group.
- Use the generated app bundle and real Home Screen customization on fresh, dedicated Simulators. Composer exports alone do not prove installation.
- Public acceptance boundaries are the built bundle icon metadata, installed Home Screen, and native image exports. Observe the current missing primary-icon setting and reported neck seam before changing them. This resource-only work has no new Swift business logic; validate visually rather than add tests that mirror asset contents.

## Risks / Trade-offs

- Partition-only source layers have no hidden pixels. Inspect seams and system movement; combine native treatment for adjacent parts when independent treatment produces an edge.
- Shared source edits can block broad checks. Preserve and report unrelated failures rather than edit them.
- Appearance controls vary by runtime. Verify actual settings and state on each tested Simulator; name any unavailable mode.
