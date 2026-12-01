#!/usr/bin/env python3
"""Fast offline GDScript sanity check (mixed tabs/spaces, duplicate dict keys)."""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
KEY_RE = re.compile(r'^\s*"([^"]+)"\s*:')


def check_file(path: pathlib.Path) -> list[str]:
    errors: list[str] = []
    text = path.read_text(encoding="utf-8")
    brace_depth = 0
    dict_keys: dict[int, set[str]] = {}
    for lineno, line in enumerate(text.splitlines(), 1):
        stripped = line.lstrip(" \t")
        if not stripped or stripped.startswith("#"):
            continue
        indent = line[: len(line) - len(stripped)]
        if " " in indent and "\t" in indent:
            errors.append(f"{path.relative_to(ROOT)}:{lineno}: mixed tabs and spaces in indentation")

        if "{" in line:
            for _ in range(line.count("{")):
                brace_depth += 1
                dict_keys[brace_depth] = set()
        m = KEY_RE.match(line)
        if m and brace_depth > 0:
            key = m.group(1)
            if key in dict_keys[brace_depth]:
                errors.append(f"{path.relative_to(ROOT)}:{lineno}: duplicate dictionary key '{key}'")
            dict_keys[brace_depth].add(key)
        if "}" in line:
            for _ in range(line.count("}")):
                dict_keys.pop(brace_depth, None)
                brace_depth = max(0, brace_depth - 1)
    return errors


def main() -> int:
    all_errors: list[str] = []
    for gd in sorted(ROOT.rglob("*.gd")):
        if ".godot" in gd.parts or "addons" in gd.parts:
            continue
        all_errors.extend(check_file(gd))
    if all_errors:
        print("\n".join(all_errors), file=sys.stderr)
        return 1
    print("gd_lint: OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())
