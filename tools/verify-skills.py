#!/usr/bin/env python3
"""Validate repository skill discovery, provenance, content integrity, shape, and routing.

The check collects every failure and prints them together. The limits and routing homes are in
docs/skills.md, Integrity and updates.
"""
import hashlib
import json
import pathlib
import re

MAX_DESCRIPTION = 1024
MAX_BODY_LINES = 500
TRIGGER = re.compile(r"\bUse (?:when|for|before|after|on)\b")
# Confusable pairs: each description sends the neighbor's task to the neighbor ("use <neighbor>").
NEIGHBORS = {
    "design-review": ("ios-motion-review", "swiftui-pro"),
    "html": ("ios-html-mockup",),
    "ios-motion-design": ("ios-motion-review",),
    "ios-motion-review": ("ios-motion-design",),
    "swiftui-expert-skill": ("swiftui-pro",),
    "swiftui-pro": ("swiftui-expert-skill",),
}
MAX_VAGUE_ASKS = 8
LINK = re.compile(r"\[[^\]]*\]\(([^\s)]+)(?:\s+[^)]*)?\)")
CODE = re.compile(r"`([^`]+)`")


def tree_hashes(folder):
    """Return the file hashes and the tree hash of a skill folder, as the lock records them."""
    files = {
        p.relative_to(folder).as_posix(): hashlib.sha256(p.read_bytes()).hexdigest()
        for p in sorted(folder.rglob("*")) if p.is_file()
    }
    tree = hashlib.sha256("".join(f"{path}\0{value}\n" for path, value in sorted(files.items())).encode())
    return files, tree.hexdigest()


def frontmatter(text):
    """Return the top-level scalar fields and the body of a SKILL.md, or (None, text) without frontmatter.

    shortcut: reads plain, quoted, and folded (>) or literal (|) scalars only; nested values come back as raw
    text. Use a YAML library when a skill needs more and the project accepts the dependency.
    """
    match = re.match(r"\A---\n(.*?)\n---(?:\n|$)", text, re.DOTALL)
    if not match:
        return None, text
    fields, lines, index = {}, match.group(1).split("\n"), 0
    while index < len(lines):
        field = re.match(r"([A-Za-z0-9_-]+):(?:[ \t]+(.*))?$", lines[index])
        index += 1
        if not field:
            continue
        value, block = (field.group(2) or "").strip(), []
        while index < len(lines) and (lines[index][:1] in (" ", "\t") or not lines[index].strip()):
            block.append(lines[index].strip())
            index += 1
        while block and not block[-1]:
            block.pop()
        if value[:1] == "|":
            value = "\n".join(block)
        elif value[:1] == ">":
            value = re.sub(r" ?\n ?", "\n", " ".join(line or "\n" for line in block))
        elif value[:1] == "'" and value.endswith("'") and len(value) > 1:
            value = value[1:-1].replace("''", "'")
        elif value[:1] == '"' and value.endswith('"') and len(value) > 1:
            value = json.loads(value)
        elif block:
            value = " ".join([value, *block]).strip()
        fields[field.group(1)] = value
    return fields, text[match.end():]


def tables(text):
    """Yield each Markdown table as a list of rows; a row is a list of cell texts."""
    rows = []
    for line in [*text.split("\n"), ""]:
        if line.startswith("|"):
            rows.append([cell.strip() for cell in line.strip().strip("|").split("|")])
        elif rows:
            yield rows
            rows = []


def section(text, title):
    """Return the text under a level-2 heading, or None."""
    match = re.search(rf"^## {re.escape(title)}\n(.*?)(?=^## |\Z)", text, re.MULTILINE | re.DOTALL)
    return match.group(1) if match else None


def check_shape(name, entry, fields, body, folder, exceptions, errors):
    description = fields.get("description", "")
    problems = []
    lines = len(body.splitlines())
    if lines > MAX_BODY_LINES:
        problems.append(f"body {lines} > {MAX_BODY_LINES} lines")
    if len(description) > MAX_DESCRIPTION:
        problems.append(f"description {len(description)} > {MAX_DESCRIPTION} characters")
    if problems and name not in exceptions:
        errors.append(f"Skill shape: {name}: {'; '.join(problems)}; move detail into references/ "
                      "or add a shape_exceptions entry with a reason")
    if not problems and name in exceptions:
        errors.append(f"Stale shape exception: {name} is within the limits; remove its shape_exceptions entry")
    for neighbor in NEIGHBORS.get(name, ()):
        if not re.search(rf"\buse {re.escape(neighbor)}\b", description):
            errors.append(f"Missing neighbor clause: {name}: the description must send its neighbor's "
                          f"task to it (\"use {neighbor}\")")
    if entry["source"]["type"] != "local":
        return
    if not TRIGGER.search(description):
        errors.append(f"Missing trigger clause: {name}: add \"Use when/for/before/after/on ...\" "
                      "to the description")
    # Orphan rule: a reference that no reachable document names cannot load.
    references = sorted((folder / "references").glob("*.md"))
    reached, queue = set(), [folder / "SKILL.md"]
    while queue:
        text = queue.pop().read_text()
        for reference in references:
            if reference not in reached and re.search(rf"(?<![\w-]){re.escape(reference.name)}\b", text):
                reached.add(reference)
                queue.append(reference)
    for reference in references:
        if reference not in reached:
            errors.append(f"Orphan reference: {name}/references/{reference.name}: link or name it "
                          "from SKILL.md or a file that SKILL.md reaches")


def check_routing(root, names, errors):
    """Every skill has a routing home in docs/skills.md, and every route names an existing skill."""
    text = (root / "docs/skills.md").read_text()
    homes = set()
    for table in tables(text):
        if table[0][0] == "Skill":
            for row in table[2:]:
                homes.update(CODE.findall(row[0]))
    openspec = section(text, "OpenSpec integrations") or ""
    homes.update(token for token in CODE.findall(openspec.strip().split("\n\n")[0]) if token.startswith("openspec-"))
    for name in sorted(names - homes):
        errors.append(f"Unrouted skill: {name}: add it to a skill table in docs/skills.md")
    for token in sorted(homes - names):
        errors.append(f"Stale route in docs/skills.md: `{token}` names no skill folder")
    skills = (root / ".agents/skills").resolve()
    for link in LINK.findall(text):
        target = (root / "docs" / link.split("#", 1)[0]).resolve()
        if target.is_relative_to(skills) and not target.exists():
            errors.append(f"Invalid skill link in docs/skills.md: {link}")
    asks = section(text, "Vague asks")
    rows = [row for table in tables(asks or "") for row in table[2:]]
    if not rows or len(rows) > MAX_VAGUE_ASKS:
        errors.append(f"Vague asks: docs/skills.md needs a Vague asks table with 1 to {MAX_VAGUE_ASKS} rows")


def verify(root):
    errors = []
    lock = json.loads((root / "skills-lock.json").read_text())
    if lock.get("schema_version") != 1:
        raise ValueError("Unsupported skill lock schema")
    base = root / ".agents/skills"
    skills = lock["skills"]
    folders = {p.name for p in base.iterdir() if p.is_dir()}
    if folders != set(skills):
        errors.append("Skill inventory differs from lock")
    metadata = lock.get("metadata_sha256", {})
    actual_metadata = {p.relative_to(root).as_posix() for p in base.iterdir() if not p.is_dir()}
    if actual_metadata != set(metadata):
        errors.append("Skill metadata inventory differs from lock")
    for name, digest in metadata.items():
        path = root / name
        if path.is_symlink() or not path.is_file() or hashlib.sha256(path.read_bytes()).hexdigest() != digest:
            errors.append(f"Skill metadata differs from lock: {name}")
    # The generator also writes the /opsx commands; lock them like the generated skills.
    commands = root / ".claude/commands/opsx"
    expected_commands = lock.get("commands_sha256", {})
    actual_commands = {p.relative_to(root).as_posix() for p in commands.glob("*") if commands.is_dir()}
    if actual_commands != set(expected_commands):
        errors.append("Generated command inventory differs from lock")
    for name, digest in expected_commands.items():
        path = root / name
        if path.is_symlink() or not path.is_file() or hashlib.sha256(path.read_bytes()).hexdigest() != digest:
            errors.append(f"Generated command differs from lock: {name}")
    mirror = root / ".claude/skills"
    if not mirror.is_symlink() or mirror.readlink() != pathlib.Path("../.agents/skills"):
        errors.append("Claude skills must link to ../.agents/skills")
    exceptions = lock["shape_exceptions"]
    for name, reason in exceptions.items():
        if name not in skills or not isinstance(reason, str) or not reason.strip():
            errors.append(f"Invalid shape exception: {name}: name a locked skill and give a reason")
    for name, entry in skills.items():
        folder = base / name
        if not folder.is_dir() or folder.is_symlink():
            errors.append(f"Invalid skill directory: {name}")
            continue
        if any(p.is_symlink() for p in folder.rglob("*")):
            errors.append(f"Symlink inside canonical skill: {name}")
            continue
        hashes, digest = tree_hashes(folder)
        if hashes != entry["files_sha256"]:
            errors.append(f"Skill content differs from lock: {name}")
        elif digest != entry["tree_sha256"]:
            errors.append(f"Skill tree hash differs: {name}")
        source = entry["source"]
        if source["type"] == "github":
            if not re.fullmatch(r"[0-9a-f]{40}", source["revision"]):
                errors.append(f"Unpinned upstream: {name}")
            if not source["repository"].startswith("https://github.com/") or not source["path"]:
                errors.append(f"Invalid upstream source: {name}")
            if not (folder / "LICENSE").is_file():
                errors.append(f"Missing upstream license: {name}")
        elif source["type"] == "archive":
            filename = source.get("filename")
            version = source.get("version")
            archive_hash = source.get("sha256")
            if (
                not isinstance(filename, str)
                or not re.fullmatch(r"[^/\\\x00-\x1f]+\.zip", filename)
                or not isinstance(version, str)
                or not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", version)
                or not isinstance(archive_hash, str)
                or not re.fullmatch(r"[0-9a-f]{64}", archive_hash)
            ):
                errors.append(f"Invalid archive source: {name}")
            # Record unstated terms as NOASSERTION; a separate license file is not required.
            if not isinstance(entry.get("license"), str) or not entry["license"].strip():
                errors.append(f"Missing archive license: {name}")
        elif source["type"] == "local":
            if source.get("author") != "po4yka" or entry["license"] != "PolyForm-Noncommercial-1.0.0":
                errors.append(f"Invalid local provenance: {name}")
        elif source["type"] == "generated":
            generator = source["generator"]
            manifest = json.loads((root / "package.json").read_text())
            package_lock = json.loads((root / "package-lock.json").read_text())
            package = package_lock["packages"].get(f"node_modules/{generator}", {})
            if manifest["devDependencies"].get(generator) != source["version"]:
                errors.append(f"Generator dependency differs from provenance: {name}")
            elif package.get("version") != source["version"] or package.get("integrity") != source["package_integrity"]:
                errors.append(f"Generator lock differs from provenance: {name}")
            if generator != "@fission-ai/openspec" or source["profile"] != "core":
                errors.append(f"Unsupported skill generator: {name}")
            if not re.fullmatch(r"[0-9a-f]{40}", source["revision"]) or not source["repository"].startswith("https://github.com/"):
                errors.append(f"Invalid generated source: {name}")
            if entry["license"] != "MIT" or not (folder / "LICENSE").is_file():
                errors.append(f"Missing generated skill license: {name}")
        else:
            errors.append(f"Unknown source: {name}")
            continue
        fields, body = frontmatter((folder / "SKILL.md").read_text())
        if fields is None:
            errors.append(f"Missing frontmatter: {name}")
            continue
        if fields.get("name") != name:
            errors.append(f"Invalid skill name: {name}")
        if not fields.get("description"):
            errors.append(f"Missing description: {name}")
        check_shape(name, entry, fields, body, folder, exceptions, errors)
        for document in folder.rglob("*.md"):
            for link in LINK.findall(document.read_text()):
                if re.match(r"[a-zA-Z][a-zA-Z0-9+.-]*:", link) or link.startswith("#"):
                    continue
                target = (document.parent / link.split("#", 1)[0]).resolve()
                if not target.is_relative_to(root.resolve()) or not target.exists():
                    errors.append(f"Invalid resource in {document.relative_to(root)}: {link}")
    check_routing(root, folders & set(skills), errors)
    if errors:
        raise ValueError("\n".join(errors))
    print(f"Verified {len(skills)} skills, licenses, resources, shape, routing, and discovery link.")


if __name__ == "__main__":
    try:
        verify(pathlib.Path(__file__).resolve().parents[1])
    except (ValueError, KeyError, OSError) as error:
        raise SystemExit(str(error)) from error
