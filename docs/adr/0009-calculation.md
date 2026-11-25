# 0009. Decisions in Calculation

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiCore: Calculation

- A present operand of the wrong kind is rejected before a missing operand can short-circuit the step. (`Sources/VeyrandiCore/Domain/Calculation/CalculationArithmetic.swift`)
- A declared-missing field is a gap, not a value, so it has no datum. (`Sources/VeyrandiCore/Domain/Calculation/CalculationDatum.swift`)
- descriptionLimit limits only the display of gap text. Structured gaps stay complete in the basis and the trace. (`Sources/VeyrandiCore/Domain/Calculation/CalculationEvaluation.swift`)
- A read basis is only an assertion of a trusted adapter. It grants no access and performs no storage read. (`Sources/VeyrandiCore/Domain/Calculation/CalculationReadBasis.swift`)
- The context is canonical: equal captures compare equal whatever order the caller used. The order key is built once per input. (`Sources/VeyrandiCore/Domain/Calculation/FinancialCalculationContext.swift`)
- record(_:metadata:) captures a record in the space of its own metadata, so the reference cannot disagree with it. (`Sources/VeyrandiCore/Domain/Calculation/FinancialInputCapture.swift`)

### VeyrandiCore: Exchange rates

- The index is derived from the rates, so it never takes part in equality or hashing. (`Sources/VeyrandiCore/Domain/Calculation/ExchangeSelection.swift`)
- select(validatedRates:) needs rates whose observation IDs the caller proved unique, for example an immutable context. (`Sources/VeyrandiCore/Domain/Calculation/ExchangeSelection.swift`)
- Selection order is latest date, then manual first when preferred, then direct quote before inverted, then lower observation ID. An older manual rate never beats a newer feed rate. (`Sources/VeyrandiCore/Domain/Calculation/ExchangeSelection.swift`)
- An allowed source without ":" names the source part of a provenance such as nbg:officialReference/NBG. An allowed source with ":" must equal the whole provenance source. (`Sources/VeyrandiCore/Domain/Calculation/ExchangeSelection.swift`)
