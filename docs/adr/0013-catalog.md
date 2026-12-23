# 0013. Decisions in Catalog

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiUI: Reviewed commands

- A review that was not saved does not stay in Unfinished changes after the form closes. (`Sources/VeyrandiUI/Catalog/NativeCatalogEditor.swift`)
- A review that was not saved does not stay in Unfinished changes after the form closes. (`Sources/VeyrandiUI/Catalog/NativeCatalogOrderReview.swift`)
- A refused review has no pending command. Without the invalid flag the sheet would wait with no end. (`Sources/VeyrandiUI/Catalog/NativeCatalogOrderReview.swift`)
- A review that was not saved does not stay in Unfinished changes after the form closes. (`Sources/VeyrandiUI/Catalog/PayeesAndRules/NativeRuleEditor.swift`)

### VeyrandiUI: Templates

- A category that the new record type does not permit cannot be saved, so it leaves the template. (`Sources/VeyrandiUI/Catalog/NativeTemplateFields.swift`)
