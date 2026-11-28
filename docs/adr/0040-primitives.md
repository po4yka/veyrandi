# 0040. Decisions in Primitives

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiCore: Currency catalog

- The accepted currency codes are pinned. They do not depend on device language or region. (`Sources/VeyrandiCore/Domain/Primitives/Currency.swift`)

### VeyrandiCore: Dates

- Civil days use the proleptic Gregorian leap-year rule. They use no timezone and no calendar cutover. (`Sources/VeyrandiCore/Domain/Primitives/GregorianDay.swift`)

### VeyrandiCore: Exact decimal

- DecimalCoefficient arithmetic is exact. ExactDecimal.init(_:) is the only place that decides whether a result fits. (`Sources/VeyrandiCore/Domain/Primitives/DecimalCoefficient.swift`)

### VeyrandiCore: Identity

- DomainEntity.stableTag is a fixed name of the record type. The runtime type name changes when a type moves or is renamed, so ordering and comparing text must use stableTag. (`Sources/VeyrandiCore/Domain/Primitives/EntityPointer.swift`)

### VeyrandiCore: Money allocation

- MoneyAllocation.allocate gives each share the floor of its exact proportion in minor units. The remaining units go to the largest remainders, then to the lowest recipient ID bytes. All arithmetic is on integers. (`Sources/VeyrandiCore/Domain/Primitives/MoneyAllocation.swift`)

### VeyrandiCore: Numerical contract

- An ExactDecimal has at most 38 significant digits and a power-of-ten exponent from -128 through 127. (`Sources/VeyrandiCore/Domain/Primitives/ExactDecimal.swift`)
- Foundation Decimal hashes through Double, which merges values that differ past 17 digits. ExactDecimal hashes its canonical string instead. (`Sources/VeyrandiCore/Domain/Primitives/ExactDecimal.swift`)

### VeyrandiCore: Privacy

- DomainValidationError carries no values and no private payloads. (`Sources/VeyrandiCore/Domain/Primitives/DomainValidationError.swift`)

### VeyrandiCore: Time zones

- TimeZone(identifier:) alone accepts legacy abbreviations such as EST, PST or IST, which name different offsets in different places. DomainTimeZone accepts only canonical identifiers. Foundation omits UTC from its known list, so the code adds it. (`Sources/VeyrandiCore/Domain/Primitives/DomainTimeZone.swift`)

## Checks

[Rules and their checks](../rules.md) maps the rules of this document to these checks:
[`time-zone-identifier`](../rules.md#source-rules), [`runtime-type-name`](../rules.md#source-rules).
