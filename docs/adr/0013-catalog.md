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

- A category that the new record type does not permit cannot be saved, so it leaves the template. (`Sources/VeyrandiUI/Catalog/Templates/NativeTemplateFields.swift`)
- The form covers the list while it saves, so a new row keeps its open fields until the form is closed. The form uses the identity of its route for the new template, so the list knows the row before the save. (`Sources/VeyrandiUI/Catalog/Templates/NativeTemplateList.swift`)
- The form tells the template page about its own save. A changed value is not sufficient, because a sync can change the template while the form is open. (`Sources/VeyrandiUI/Catalog/NativeCatalogEditor.swift`)
- The dash of an open field is the only visible sign that the template does not fill it, so its ink is stronger than the shared dim value, which gives 2.8:1 on a light card. (`Sources/VeyrandiUI/Catalog/Templates/NativeTemplateBlank.swift`)
- The page offers the recent records of the entry form, because the app has no rule for a frequent record. (`Sources/VeyrandiUI/Catalog/Templates/NativeTemplateList.swift`)
- The mark of a rule or a payee is 36 pt, not the 28 pt of a list row icon: it holds two letters or three characters of a currency, and three marks and the disc of the category fit in one line on the smallest iPhone. At accessibility text sizes the row has no thread, so the mark is 48 pt. (`Sources/VeyrandiUI/Catalog/PayeesAndRules/NativeRulePassage.swift`)
