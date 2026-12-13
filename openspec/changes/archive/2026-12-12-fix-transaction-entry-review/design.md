## Context

Add and Edit share a draft. A new session can persist the draft before the first input. Draft existence alone does not show that a person has made a change.

## Goals / Non-Goals

Preserve the existing save, recovery and discard commands. Keep all entry modes, system sheets, and explicit defaults. Do not change financial data or recognition.

## Decisions

Use the session to distinguish a fresh form from retained work. Keep a single source for the entered value and use a separate mask for a hidden value. Use type-specific choices and labels with a local repair action. Keep quick record changes separate from changes to an unsaved draft. Test through the installed app on synthetic books.

## Risks / Trade-offs

A clean exit must not delete a recovered draft or an attachment. A narrower screen must still show exact digits and allow access to the full category list. Check both compact and regular widths.
