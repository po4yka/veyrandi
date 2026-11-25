# 0046. Decisions in Share

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### Share extension

- The app removes a message without an amount. The extension therefore does not keep such a text and does not report it as saved. (`Share/ShareViewController.swift`)
