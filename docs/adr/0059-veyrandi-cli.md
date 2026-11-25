# 0059. Decisions in VeyrandiCLI

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### CLI

- read and commit take no other argument. A misspelled option must not send a command to another book. (`Sources/VeyrandiCLI/VeyrandiCLI.swift`)
