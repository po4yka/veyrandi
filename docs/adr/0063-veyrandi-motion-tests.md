# 0063. Decisions in VeyrandiMotionTests

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### Swift imports

- MemberImportVisibility needs CoreFoundation for the CGFloat literal initializers. The unused_import analyzer does not see member-only uses, so the lint suppression stays. (`Tests/VeyrandiMotionTests/OrbStatusLayoutTests.swift`)
