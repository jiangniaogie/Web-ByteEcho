#!/usr/bin/env python3
"""Validate a commit message against the CVTE system-software LOG shape."""

from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path


PRIMARY = {"bugfix", "feature", "config", "merge", "revert"}
SUBJECT_RE = re.compile(
    r"^\[(?P<primary>[^\]]+)\](?P<secondary>(?:\[[^\]\r\n]+\])+)[ \t]+(?P<summary>\S.*)$"
)
JIRA_RE = re.compile(r"^JIRA#[A-Z][A-Z0-9_]*-\d+$")
CJK_RE = re.compile(r"[\u3400-\u9fff]")


def read_message(path: str | None) -> str:
    if path and path != "-":
        return Path(path).read_text(encoding="utf-8-sig")
    return sys.stdin.read()


def section_value(lines: list[str], marker: str) -> tuple[int | None, str]:
    for index, line in enumerate(lines):
        if line.startswith(marker):
            chunks = [line[len(marker) :].strip()]
            cursor = index + 1
            while cursor < len(lines) and not re.match(r"^\[(what|why|how)\]", lines[cursor]):
                if lines[cursor].strip():
                    chunks.append(lines[cursor].strip())
                cursor += 1
            return index, " ".join(chunk for chunk in chunks if chunk).strip()
    return None, ""


def validate(message: str, require_jira: bool = False) -> tuple[list[str], list[str]]:
    errors: list[str] = []
    warnings: list[str] = []
    lines = message.replace("\r\n", "\n").replace("\r", "\n").split("\n")
    while lines and not lines[-1].strip():
        lines.pop()

    if not lines:
        return ["commit message is empty"], warnings

    subject_match = SUBJECT_RE.match(lines[0])
    primary = ""
    secondary_tags: list[str] = []
    if not subject_match:
        errors.append(
            "subject must be: [bugfix|feature|config|merge|revert][secondary...] English summary"
        )
    else:
        primary = subject_match.group("primary")
        summary = subject_match.group("summary").strip()
        secondary_tags = re.findall(r"\[([^\]]+)\]", subject_match.group("secondary"))
        if primary not in PRIMARY:
            errors.append(f"unsupported or non-lowercase primary keyword: {primary!r}")
        if not re.search(r"[A-Za-z]", summary) or CJK_RE.search(summary):
            errors.append("subject summary must be a concise English description")
        if len(summary) < 8:
            warnings.append("subject summary is unusually short")

    if len(lines) < 2 or lines[1].strip():
        errors.append("add exactly one blank line after the subject")

    indexes: dict[str, int] = {}
    values: dict[str, str] = {}
    # Search from the line after the subject so diagnostics remain useful even
    # when the required blank separator is missing.
    body_lines = lines[1:] if len(lines) > 1 else []
    for name in ("what", "why", "how"):
        index, value = section_value(body_lines, f"[{name}]")
        if index is None:
            errors.append(f"missing [{name}] section")
        else:
            indexes[name] = index
            values[name] = value
            if not value:
                errors.append(f"[{name}] section is empty; use none only when allowed")

    if len(indexes) == 3 and not (indexes["what"] < indexes["why"] < indexes["how"]):
        errors.append("sections must appear in [what], [why], [how] order")

    jira_tags = [tag for tag in secondary_tags if tag.upper().startswith("JIRA#")]
    for tag in jira_tags:
        if not JIRA_RE.match(tag):
            errors.append(f"invalid JIRA tag format: [{tag}]")
    if require_jira and not jira_tags:
        errors.append("Gerrit policy requires a [JIRA#PROJECT-123] secondary keyword")

    if primary == "merge" and secondary_tags:
        if not any(tag.upper().startswith("BUGID") or "@" in tag for tag in secondary_tags):
            warnings.append("merge should identify a BUGID or source branch/version")
    if primary == "revert" and secondary_tags:
        if not any("@" in tag or re.search(r"[0-9a-fA-F]{7,40}", tag) for tag in secondary_tags):
            warnings.append("revert should identify the reverted version or commit")
    if primary in {"bugfix", "feature"} and not jira_tags:
        warnings.append("add a JIRA or bug identifier when one exists")

    normalized_values = {value.lower() for value in values.values() if value}
    if len(normalized_values) == 1 and len(values) == 3:
        warnings.append("[what], [why], and [how] contain identical text")

    return errors, warnings


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("message_file", nargs="?", help="UTF-8 message file; omit or use - for stdin")
    parser.add_argument("--require-jira", action="store_true", help="require a Gerrit-style JIRA tag")
    args = parser.parse_args()

    try:
        message = read_message(args.message_file)
    except (OSError, UnicodeError) as error:
        print(f"ERROR: cannot read commit message: {error}")
        return 2

    errors, warnings = validate(message, require_jira=args.require_jira)
    for warning in warnings:
        print(f"WARNING: {warning}")
    for error in errors:
        print(f"ERROR: {error}")

    if errors:
        print(f"INVALID: {len(errors)} error(s), {len(warnings)} warning(s)")
        return 1
    print(f"VALID: 0 errors, {len(warnings)} warning(s)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
