# Design

## Context

A report currently captures all records before selection. A prepared command can outlive the review that a separate store retains. Each consumer must retain the same meaning for a selected amount.

## Goals / Non-Goals

Serve long histories, preserve exact data and give the person a safe next action. Keep the existing trust boundaries and the pre-release storage policy.

## Decisions

Use the ledger generation to bind indexed reads to a single book. Retain complete dependencies for selected operations. Keep validation limits for individual untrusted inputs. Check receipts before cancellation and distinguish an incompatible category from corrupt data. Restore the original scope before a question review. Identify monthly files by book and period. Keep each monetary value with its unit and role.

## Risks / Trade-offs

Indexes cost memory and must track edits and removal. Check results against the source ledger. A partial comparison can suggest the wrong direction, so stop it before model input. Keep deferred exports private and recoverable.
