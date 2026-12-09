# 0033. Decisions in Numerics

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiCore: Money rounding

- ExactRational is a reduced exact fraction. No operation converts a financial value to binary floating point. (`Sources/VeyrandiCore/Domain/Numerics/ExactRational.swift`)
- Quantization uses long division past the radix point. It never builds numerator times 10^scale as an accepted magnitude. (`Sources/VeyrandiCore/Domain/Numerics/QuantizedDecimal.swift`)

### VeyrandiCore: Numerics

- Every zero is 0/1. The general path would find a common divisor of 1 and return the other operand unchanged, so the code shortcuts it. (`Sources/VeyrandiCore/Domain/Numerics/RationalArithmetic.swift`)
- All validated finite Decimal values fit the larger rational representation. (`Sources/VeyrandiCore/Domain/Numerics/RationalRepresentation.swift`)
- The conversion has no lossy or oversized input, because ExactDecimal owns its grammar and bounds. A separate unchecked conversion keeps the public decimal-to-rational initializer total. (`Sources/VeyrandiCore/Domain/Numerics/RationalRepresentation.swift`)
- Division is Knuth Algorithm D in base 10^9. Scratch values are not range checked, so a divisor at the digit limit divides without a checked intermediate. (`Sources/VeyrandiCore/Domain/Primitives/UnsignedDivision.swift`)
- The divisor is normalized so its leading limb is at least base/2. The quotient estimate is then off by at most two. (`Sources/VeyrandiCore/Domain/Primitives/UnsignedDivision.swift`)
- scratchMultiplied is for at most digitsPerLimb digits. Its result is scratch and is not range checked. (`Sources/VeyrandiCore/Domain/Primitives/UnsignedMagnitude.swift`)
