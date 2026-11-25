# 0017. Decisions in Converter

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiUI: Currency converter

- The converter has a separate state for rates that are not read yet or that failed to read. That state is not "no rate for this pair". (`Sources/VeyrandiUI/Converter/NativeConverterSheet.swift`)
- The converter uses the same reference day as the other screens. Rate age and future rates follow that day. (`Sources/VeyrandiUI/Converter/NativeConverterSheet.swift`)
