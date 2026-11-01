#!/usr/bin/env node
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { Client } from "@modelcontextprotocol/sdk/client/index.js";
import { StdioClientTransport } from "@modelcontextprotocol/sdk/client/stdio.js";

const root = path.dirname(path.dirname(fileURLToPath(import.meta.url)));
if (process.argv.length !== 2) {
  console.error("Usage: node tools/test-swift-lsp.mjs");
  process.exit(2);
}

const transport = new StdioClientTransport({
  command: "/bin/bash",
  args: [path.join(root, "tools/swift-lsp-mcp.sh")],
  cwd: root,
  stderr: "inherit",
});
const client = new Client({ name: "veyrandi-lsp-check", version: "1.0.0" });

async function call(name, args) {
  const response = await client.callTool({ name, arguments: args }, undefined, { timeout: 90000 });
  assert.ok(!response.isError, `${name}: ${JSON.stringify(response.content)}`);
  const content = response.content.filter(item => item.type === "text").map(item => item.text).join("\n");
  return JSON.parse(content);
}

async function position(relativePath, marker) {
  const file_path = path.join(root, relativePath);
  const source = await readFile(file_path, "utf8");
  const offset = source.indexOf(marker);
  assert.ok(offset >= 0, `Missing smoke-test symbol ${marker}`);
  const lines = source.slice(0, offset).split("\n");
  return { file_path, line: lines.length, column: lines.at(-1).length + 1 };
}

try {
  await client.connect(transport);
  const { tools } = await client.listTools();
  for (const name of ["lsp_goto_definition", "lsp_hover", "lsp_find_references", "lsp_diagnostics"]) {
    assert.ok(tools.some(tool => tool.name === name), `Missing MCP tool: ${name}`);
  }
  const shell = await position("App/NativeAppView.swift", "AppShell(");
  const definition = await call("lsp_goto_definition", shell);
  assert.ok(definition.definitions.some(item => item.path === path.join(root, "Sources/VeyrandiUI/Shell/AppShell.swift")),
    `App-to-package definition failed: ${JSON.stringify(definition)}`);
  const identity = await position("Sources/VeyrandiUI/Privacy/PrivacyCover.swift", "AppIdentity.name");
  const hover = await call("lsp_hover", identity);
  assert.ok(JSON.stringify(hover).includes("AppIdentity"), `Missing Swift hover: ${JSON.stringify(hover)}`);
  const core = await position("Sources/VeyrandiCore/AppIdentity.swift", "AppIdentity");
  const references = await call("lsp_find_references", { ...core, include_declaration: false });
  assert.ok(references.references.some(item => item.path === identity.file_path),
    `Core-to-UI references failed: ${JSON.stringify(references)}`);
  const diagnostics = await call("lsp_diagnostics", { file_path: shell.file_path });
  assert.ok(Array.isArray(diagnostics.diagnostics), "Missing diagnostics result");
  assert.ok(!diagnostics.diagnostics.some(item => item.severity === "error" || item.severity === 1),
    `App diagnostics contain errors: ${JSON.stringify(diagnostics)}`);
  console.log("Swift LSP MCP smoke passed: initialization, tools, cross-module definition, hover, references, diagnostics.");
} finally {
  await client.close();
}
