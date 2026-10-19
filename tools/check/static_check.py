"""Graph Escape static checks (no Godot needed). Run from anywhere:
    python tools/check/static_check.py
Checks
  1. .tscn/.tres: no line starting with '#' outside a string (it breaks the node above).
  2. .tscn/.tres: every ext_resource path="res://..." exists.
  3. git diff --check (unstaged and staged).
  4. untracked .uid files: WARN when the source file exists (commit both),
     ERROR when the source file is gone (orphan).
Exit code 1 when any ERROR is found; WARN alone exits 0.
"""
import os
import re
import subprocess
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SKIP_DIRS = {".godot", ".git", ".claude", "build", "UI_Imageset"}
EXT_RE = re.compile(r'^\[ext_resource\b[^\]]*?\bpath="(res://[^"]+)"')

errors = []
warnings = []


def rel(path):
    return os.path.relpath(path, ROOT).replace("\\", "/")


def resource_files():
    for base, dirs, files in os.walk(ROOT):
        dirs[:] = [d for d in dirs if d not in SKIP_DIRS and not os.path.exists(os.path.join(base, d, ".gdignore"))]
        for name in files:
            if name.endswith((".tscn", ".tres")):
                yield os.path.join(base, name)


def unescaped_quotes(line):
    count, escaped = 0, False
    for ch in line:
        if escaped:
            escaped = False
        elif ch == "\\":
            escaped = True
        elif ch == '"':
            count += 1
    return count


def check_resource(path):
    with open(path, encoding="utf-8") as fh:
        lines = fh.read().split("\n")
    in_string = False
    for number, line in enumerate(lines, 1):
        if not in_string:
            if line.lstrip().startswith("#"):
                errors.append(f"{rel(path)}:{number}: '#' line in a scene/resource file (breaks the node above)")
            match = EXT_RE.match(line)
            if match:
                target = os.path.join(ROOT, match.group(1)[len("res://"):])
                if not os.path.exists(target):
                    errors.append(f"{rel(path)}:{number}: ext_resource path missing: {match.group(1)}")
        if unescaped_quotes(line) % 2 == 1:
            in_string = not in_string


def git(*args):
    return subprocess.run(["git", "-C", ROOT, *args], capture_output=True, text=True, encoding="utf-8", errors="replace")


def check_git():
    for label, args in (("git diff --check", ["diff", "--check"]), ("git diff --cached --check", ["diff", "--cached", "--check"])):
        result = git(*args)
        if result.returncode not in (0, 2):
            warnings.append(f"{label}: could not run ({result.stderr.strip()})")
        elif result.stdout.strip():
            for line in result.stdout.strip().splitlines():
                errors.append(f"{label}: {line}")
    result = git("ls-files", "--others", "--exclude-standard", "--", "*.uid")
    if result.returncode != 0:
        warnings.append(f"untracked .uid: could not run git ({result.stderr.strip()})")
        return
    for uid in result.stdout.split():
        source = os.path.join(ROOT, uid[: -len(".uid")])
        if os.path.exists(source):
            tracked = git("ls-files", "--error-unmatch", "--", uid[: -len(".uid")]).returncode == 0
            state = "tracked" if tracked else "untracked"
            warnings.append(f"{uid}: untracked .uid ({state} source) - add it with its source")
        else:
            errors.append(f"{uid}: orphan .uid (source file missing)")


def main():
    count = 0
    for path in resource_files():
        count += 1
        check_resource(path)
    check_git()
    for line in errors:
        print("[ERROR] " + line)
    for line in warnings:
        print("[WARN] " + line)
    print(f"STATIC_CHECK {'FAILED' if errors else 'PASSED'}: {count} scene/resource files, {len(errors)} errors, {len(warnings)} warnings")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
