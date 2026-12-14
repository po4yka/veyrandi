#!/usr/bin/env node
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, symlinkSync, writeFileSync, createReadStream } from "node:fs";
import http from "node:http";
import os from "node:os";
import path from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const root = path.dirname(path.dirname(fileURLToPath(import.meta.url)));
if (process.argv.length !== 2) {
  console.error("Usage: node tools/test-skills-archive.mjs");
  process.exit(2);
}

const modules = path.join(root, "node_modules");
const { downloadSource } = await import(pathToFileURL(path.join(modules, "skills/dist/_chunks/remove.mjs")));
assert.equal(typeof downloadSource, "function", "skills no longer has downloadSource in dist/_chunks/remove.mjs");
const version = name => JSON.parse(readFileSync(path.join(modules, name, "package.json"), "utf8")).version;

const work = mkdtempSync(path.join(os.tmpdir(), "veyrandi-skills-archive-"));
const skill = "---\nname: sample\ndescription: A sample skill for the archive check.\n---\n\n# Sample\n";
const archive = (name, flags, source) =>
  execFileSync("tar", [flags, path.join(work, name), "-C", path.join(work, source), "sample"], {
    env: { ...process.env, COPYFILE_DISABLE: "1" },
  });

mkdirSync(path.join(work, "plain/sample/references"), { recursive: true });
writeFileSync(path.join(work, "plain/sample/SKILL.md"), skill);
writeFileSync(path.join(work, "plain/sample/references/note.md"), "note\n");
archive("plain.tgz", "-czf", "plain");
archive("plain.tar", "-cf", "plain");

mkdirSync(path.join(work, "link/sample"), { recursive: true });
writeFileSync(path.join(work, "link/sample/SKILL.md"), skill);
symlinkSync("/etc/hosts", path.join(work, "link/sample/escape"));
archive("link.tgz", "-czf", "link");

const server = http.createServer((request, response) => {
  response.writeHead(200, { "content-type": "application/octet-stream" });
  createReadStream(path.join(work, path.basename(request.url))).pipe(response);
});
await new Promise(resolve => server.listen(0, "127.0.0.1", resolve));

async function extracted(name) {
  const result = await downloadSource(`http://127.0.0.1:${server.address().port}/${name}`);
  try {
    assert.equal(result.kind, "archive", name);
    assert.equal(readFileSync(path.join(result.rootDir, "SKILL.md"), "utf8"), skill, name);
    return readdirSync(result.rootDir, { recursive: true }).sort();
  } finally {
    rmSync(result.tempDir, { recursive: true, force: true });
  }
}

try {
  const files = ["SKILL.md", "references", "references/note.md"];
  assert.deepEqual(await extracted("plain.tgz"), files);
  assert.deepEqual(await extracted("plain.tar"), files);
  assert.deepEqual(await extracted("link.tgz"), ["SKILL.md"]);
  console.log(`skills ${version("skills")} extracts archives with tar ${version("tar")}; a symbolic link entry is not extracted.`);
} finally {
  server.close();
  rmSync(work, { recursive: true, force: true });
}
