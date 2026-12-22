#!/usr/bin/env python3
"""Fails if a Supabase secret key is committed: an sb_secret_ key or a service_role JWT.

The publishable key (sb_publishable_...) and the anon JWT may be public: they pass.
Reads every file tracked by git. Run from anywhere in the repository.
Limits: a file with NUL bytes (binary, or text saved as UTF-16) is skipped; a placeholder made of
sb_secret_ and eight x's is flagged on purpose (not spelled out here, or this file would fail).
"""
import base64
import json
import re
import subprocess
import sys

SB_SECRET = re.compile(r"sb_secret_\w{8,}")
JWT = re.compile(r"eyJ[A-Za-z0-9_-]+\.(eyJ[A-Za-z0-9_-]+)\.[A-Za-z0-9_-]*")
MESSAGE = ("SECRET KEY in {path} line {line}: remove it, then create a new secret key "
           "in the Supabase dashboard (this one must be considered leaked).")


def is_service_role(payload):
    try:
        data = json.loads(base64.urlsafe_b64decode(payload + "=" * (-len(payload) % 4)))
    except ValueError:
        return False
    return isinstance(data, dict) and data.get("role") == "service_role"


def secret_lines(text):
    for number, line in enumerate(text.splitlines(), start=1):
        if SB_SECRET.search(line) or any(is_service_role(m.group(1)) for m in JWT.finditer(line)):
            yield number


def main():
    root = subprocess.run(["git", "rev-parse", "--show-toplevel"], capture_output=True,
                          text=True, check=True).stdout.strip()
    paths = subprocess.run(["git", "ls-files", "-z"], cwd=root, capture_output=True,
                           text=True, check=True).stdout.split("\0")
    found = 0
    for path in filter(None, paths):
        try:
            with open(f"{root}/{path}", "rb") as f:
                data = f.read()
        except OSError:
            continue
        if b"\0" in data:
            continue
        for number in secret_lines(data.decode("utf-8", "replace")):
            print(MESSAGE.format(path=path, line=number))
            found += 1
    if found:
        return 1
    print("ok: no secret key in the tracked files")
    return 0


if __name__ == "__main__":
    sys.exit(main())
