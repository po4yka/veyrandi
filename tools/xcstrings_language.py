#!/usr/bin/env python3
"""Move and check one language in the String Catalogs.

Usage:
  tools/xcstrings_language.py missing LANG           print each entry without LANG as one JSON line
  tools/xcstrings_language.py apply LANG FILE...     write translated JSON lines {"catalog", "key", "value"}
  tools/xcstrings_language.py take LANG GIT_REF      copy LANG from the catalogs of GIT_REF (after a merge of main)
  tools/xcstrings_language.py check [LANG...]        check completeness, plural forms, placeholders, and arrows

A "value" is a string, a {"one": ..., "other": ...} object of plural forms, or a complete localization object.
"""
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
TEST_DATA = "SnapshotTests/Localizable.xcstrings"
ONE_FORM = {"ja", "ko", "zh-Hans", "zh-Hant", "id", "vi", "th"}
PLURALS = {"zero", "one", "two", "few", "many", "other"}
SPECIFIER = re.compile(r"%(?:(\d+)\$)?(#@\w+@|arg|(?:[-+0#]*\d*(?:\.\d+)?)(?:hh|h|ll|l|q|z|t|j)?[@dDiuUxXoOfFeEgGaAcCsSp])")
ARROW = re.compile("[←→]")
NAME = re.compile(r"\$\{\w+\}")


def git(*arguments, root=ROOT):
    return subprocess.run(["git", *arguments], cwd=root, check=True, capture_output=True, text=True).stdout


def catalogs(root=ROOT):
    return [path for path in git("ls-files", "*.xcstrings", root=root).split() if path != TEST_DATA]


def render(data, original):
    """Return the catalog text in the style of the original text, so that a diff shows only real changes."""
    source = json.loads(original)
    ending = "\n" if original.endswith("\n") else ""
    for separators in ((",", " : "), (",", ": ")):
        for sort_keys in (False, True):
            options = {"ensure_ascii": False, "indent": 2, "separators": separators, "sort_keys": sort_keys}
            if json.dumps(source, **options) + ending == original:
                return json.dumps(data, **options) + ending
    raise ValueError("The catalog has an unknown JSON style")


def required_plurals(language):
    if language in ONE_FORM:
        return {"other"}
    if language == "ar":
        return PLURALS
    if language == "he":
        return {"one", "two", "other"}
    return {"one", "few", "many", "other"} if language in {"ru", "pl", "uk"} else {"one", "other"}


def localization(value, language):
    if isinstance(value, str):
        return {"stringUnit": {"state": "translated", "value": value}}
    if value and set(value) <= PLURALS:
        return {"variations": {"plural": {form: localization(text, language) for form, text in value.items()}}}
    return value


def forms(node):
    """Yield (plural form or None, text) for each text of a localization, without its substitutions."""
    if "stringUnit" in node:
        yield None, node["stringUnit"]["value"]
    for kind, variants in node.get("variations", {}).items():
        for form, child in variants.items():
            for inner, text in forms(child):
                yield inner or (form if kind == "plural" else None), text


def placeholders(text):
    found, position = [], 0
    for index, kind in SPECIFIER.findall(text.replace("%%", "")):
        if kind.startswith("#@") or kind == "arg":
            found.append((kind, 0))
            continue
        position += 1
        found.append((re.sub(r"^[-+0#]*\d*(?:\.\d+)?", "", kind), int(index) if index else position))
    return sorted(found) + sorted((name, 0) for name in NAME.findall(text))


def nodes(node):
    """Yield (path, node) for a localization and for each of its substitutions."""
    yield "", node
    for name, child in node.get("substitutions", {}).items():
        yield name, child


def entry_faults(key, entry, language):
    localizations = entry.get("localizations", {})
    if language not in localizations:
        return ["no value"]
    source = localizations.get("en") or localization(key, "en")
    expected = {path: max((placeholders(text) for _, text in forms(node)), key=len) for path, node in nodes(source)}
    actual = dict(nodes(localizations[language]))
    faults = []
    if set(actual) != set(expected):
        faults.append("different substitutions")
    for path in set(actual) & set(expected):
        found = list(forms(actual[path]))
        plural = {form for form, _ in found if form}
        if plural and not required_plurals(language) <= plural:
            faults.append(f"plural forms {sorted(plural)}, required {sorted(required_plurals(language))}")
        for form, text in found:
            if not text.strip():
                faults.append("empty value")
            if ARROW.search(text) and not any(ARROW.search(english) for _, english in forms(source)):
                faults.append("an arrow in place of the English words")
            present = placeholders(text)
            if present == expected[path]:
                continue
            omits_count = form in {"zero", "one", "two"} and all(
                item in expected[path] for item in present) and len(expected[path]) - len(present) == 1
            if not omits_count:
                faults.append(f"placeholders {present}, English has {expected[path]}")
    return faults


def missing(language, root=ROOT):
    for path in catalogs(root):
        for key, entry in json.loads((root / path).read_text(encoding="utf-8"))["strings"].items():
            values = entry.get("localizations", {})
            if language in values or entry.get("shouldTranslate") is False:
                continue
            row = {"catalog": path, "key": key, "en": values.get("en", key), "ru": values.get("ru")}
            if "comment" in entry:
                row["comment"] = entry["comment"]
            yield row


def write(language, additions, root=ROOT):
    """Write {catalog: {key: localization}} and return the number of written entries."""
    count = 0
    for path, values in additions.items():
        original = (root / path).read_text(encoding="utf-8")
        data = json.loads(original)
        for key, value in values.items():
            entry = data["strings"].get(key)
            if entry is None:
                continue
            merged = {**entry.get("localizations", {}), language: value}
            entry["localizations"] = dict(sorted(merged.items()))
            count += 1
        (root / path).write_text(render(data, original), encoding="utf-8")
    return count


def from_lines(language, files):
    additions = {}
    for file in files:
        for line in Path(file).read_text(encoding="utf-8").splitlines():
            if line.strip():
                row = json.loads(line)
                additions.setdefault(row["catalog"], {})[row["key"]] = localization(row["value"], language)
    return additions


def from_ref(language, ref, root=ROOT):
    additions = {}
    known = set(git("ls-tree", "-r", "--name-only", ref, root=root).splitlines())
    for path in catalogs(root):
        if path in known:
            strings = json.loads(git("show", f"{ref}:{path}", root=root))["strings"]
            additions[path] = {key: entry["localizations"][language] for key, entry in strings.items()
                               if language in entry.get("localizations", {})}
    return additions


def faults(languages=(), root=ROOT):
    """Yield one line for each fault. Without languages, check each language that a catalog has."""
    loaded = {path: json.loads((root / path).read_text(encoding="utf-8"))["strings"] for path in catalogs(root)}
    languages = sorted(set(languages) or {language for strings in loaded.values() for entry in strings.values()
                                          for language in entry.get("localizations", {}) if language != "en"})
    for path, strings in loaded.items():
        for key, entry in strings.items():
            if entry.get("shouldTranslate") is False:
                continue
            for language in languages:
                for fault in entry_faults(key, entry, language):
                    yield f"{path}: {language}: {key!r}: {fault}"


def main(arguments):
    match arguments:
        case ["missing", language]:
            for row in missing(language):
                print(json.dumps(row, ensure_ascii=False))
        case ["apply", language, *files] if files:
            print(f"{write(language, from_lines(language, files))} entries written")
        case ["take", language, ref]:
            print(f"{write(language, from_ref(language, ref))} entries written")
        case ["check", *languages]:
            found = list(faults(languages))
            print("\n".join(found) if found else "The String Catalogs are complete.")
            return 1 if found else 0
        case _:
            print(__doc__, file=sys.stderr)
            return 2
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
