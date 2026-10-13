#!/usr/bin/env python3
"""Validate repository skill discovery, provenance, and content integrity."""
import hashlib
import json
import pathlib
import re


def verify(root):
    lock = json.loads((root / "skills-lock.json").read_text())
    if lock.get("schema_version") != 1:
        raise ValueError("Unsupported skill lock schema")
    base = root / ".agents/skills"
    skills = lock["skills"]
    if {p.name for p in base.iterdir() if p.is_dir()} != set(skills):
        raise ValueError("Skill inventory differs from lock")
    metadata = lock.get("metadata_sha256", {})
    actual_metadata = {p.relative_to(root).as_posix() for p in base.iterdir() if not p.is_dir()}
    if actual_metadata != set(metadata):
        raise ValueError("Skill metadata inventory differs from lock")
    for name, digest in metadata.items():
        path = root / name
        if path.is_symlink() or hashlib.sha256(path.read_bytes()).hexdigest() != digest:
            raise ValueError(f"Skill metadata differs from lock: {name}")
    # The generator also writes the /opsx commands; lock them like the generated skills.
    commands = root / ".claude/commands/opsx"
    expected_commands = lock.get("commands_sha256", {})
    actual_commands = {p.relative_to(root).as_posix() for p in commands.glob("*") if commands.is_dir()}
    if actual_commands != set(expected_commands):
        raise ValueError("Generated command inventory differs from lock")
    for name, digest in expected_commands.items():
        path = root / name
        if path.is_symlink() or not path.is_file() or hashlib.sha256(path.read_bytes()).hexdigest() != digest:
            raise ValueError(f"Generated command differs from lock: {name}")
    mirror = root / ".claude/skills"
    if not mirror.is_symlink() or mirror.readlink() != pathlib.Path("../.agents/skills"):
        raise ValueError("Claude skills must link to ../.agents/skills")
    for name, entry in skills.items():
        folder = base / name
        if not folder.is_dir() or folder.is_symlink():
            raise ValueError(f"Invalid skill directory: {name}")
        paths = sorted(folder.rglob("*"))
        if any(p.is_symlink() for p in paths):
            raise ValueError(f"Symlink inside canonical skill: {name}")
        hashes = {
            p.relative_to(folder).as_posix(): hashlib.sha256(p.read_bytes()).hexdigest()
            for p in paths if p.is_file()
        }
        if hashes != entry["files_sha256"]:
            raise ValueError(f"Skill content differs from lock: {name}")
        digest = hashlib.sha256(
            "".join(f"{path}\0{value}\n" for path, value in sorted(hashes.items())).encode()
        ).hexdigest()
        if digest != entry["tree_sha256"]:
            raise ValueError(f"Skill tree hash differs: {name}")
        source = entry["source"]
        if source["type"] == "github":
            if not re.fullmatch(r"[0-9a-f]{40}", source["revision"]):
                raise ValueError(f"Unpinned upstream: {name}")
            if not source["repository"].startswith("https://github.com/") or not source["path"]:
                raise ValueError(f"Invalid upstream source: {name}")
            if not (folder / "LICENSE").is_file():
                raise ValueError(f"Missing upstream license: {name}")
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
                raise ValueError(f"Invalid archive source: {name}")
            # Record unstated terms as NOASSERTION; a separate license file is not required.
            if not isinstance(entry.get("license"), str) or not entry["license"].strip():
                raise ValueError(f"Missing archive license: {name}")
        elif source["type"] == "local":
            if source.get("author") != "po4yka" or entry["license"] != "PolyForm-Noncommercial-1.0.0":
                raise ValueError(f"Invalid local provenance: {name}")
        elif source["type"] == "generated":
            generator = source["generator"]
            manifest = json.loads((root / "package.json").read_text())
            package_lock = json.loads((root / "package-lock.json").read_text())
            if manifest["devDependencies"].get(generator) != source["version"]:
                raise ValueError(f"Generator dependency differs from provenance: {name}")
            package = package_lock["packages"][f"node_modules/{generator}"]
            if package["version"] != source["version"] or package["integrity"] != source["package_integrity"]:
                raise ValueError(f"Generator lock differs from provenance: {name}")
            if generator != "@fission-ai/openspec" or source["profile"] != "core":
                raise ValueError(f"Unsupported skill generator: {name}")
            if not re.fullmatch(r"[0-9a-f]{40}", source["revision"]) or not source["repository"].startswith("https://github.com/"):
                raise ValueError(f"Invalid generated source: {name}")
            if entry["license"] != "MIT" or not (folder / "LICENSE").is_file():
                raise ValueError(f"Missing generated skill license: {name}")
        else:
            raise ValueError(f"Unknown source: {name}")
        text = (folder / "SKILL.md").read_text()
        frontmatter = re.match(r"\A---\n(.*?)\n---(?:\n|$)", text, re.S)
        if not frontmatter:
            raise ValueError(f"Missing frontmatter: {name}")
        fields = frontmatter.group(1)
        if not re.search(rf"^name: {re.escape(name)}$", fields, re.M):
            raise ValueError(f"Invalid skill name: {name}")
        if not re.search(r"^description: .+", fields, re.M):
            raise ValueError(f"Missing description: {name}")
        for document in folder.rglob("*.md"):
            for link in re.findall(r"\[[^\]]*\]\(([^\s)]+)(?:\s+[^)]*)?\)", document.read_text()):
                if re.match(r"[a-zA-Z][a-zA-Z0-9+.-]*:", link) or link.startswith("#"):
                    continue
                target = (document.parent / link.split("#", 1)[0]).resolve()
                if not target.is_relative_to(root.resolve()) or not target.exists():
                    raise ValueError(f"Invalid resource in {document.relative_to(root)}: {link}")
    print(f"Verified {len(skills)} skills, licenses, resources, and discovery link.")


if __name__ == "__main__":
    try:
        verify(pathlib.Path(__file__).resolve().parents[1])
    except (ValueError, KeyError, OSError) as error:
        raise SystemExit(str(error)) from error
