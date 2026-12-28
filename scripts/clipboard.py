#!/usr/bin/env python3
"""Clipboard history for the bar (quickshell's ClipStore.qml).

Usage: clipboard.py watch | store | list | copy <id> | delete <id> | clear

One file per entry in $XDG_RUNTIME_DIR/qs-clipboard, named by its hash, newest
by mtime. That is memory, private to the user and gone at logout. Copies marked
as passwords by the app are never kept.
"""
import hashlib
import json
import os
import re
import subprocess
import sys
from pathlib import Path

DIR = Path(os.environ.get("XDG_RUNTIME_DIR") or f"/run/user/{os.getuid()}") / "qs-clipboard"
IMAGES = {"image/png": "png", "image/jpeg": "jpg", "image/webp": "webp", "image/gif": "gif", "image/bmp": "bmp"}
TEXTS = ("text/plain;charset=utf-8", "UTF8_STRING", "text/plain", "STRING", "TEXT")
# Entries, bytes in one, bytes in all: the oldest go first
KEEP, MAX_ONE, MAX_ALL = 25, 10_000_000, 100_000_000
ID = re.compile(r"[0-9a-f]{32}\.(txt|png|jpg|webp|gif|bmp)")


def entries():
    """Newest first"""
    found = [p for p in DIR.iterdir() if ID.fullmatch(p.name)] if DIR.is_dir() else []
    return sorted(found, key=lambda p: p.stat().st_mtime_ns, reverse=True)


def pick(types):
    """(mime, extension) to keep for what is offered, or None. Text wins over
    an image: spreadsheets offer a picture of the cells too."""
    for mime in TEXTS:
        if mime in types:
            return mime, "txt"
    return next(((m, ext) for m, ext in IMAGES.items() if m in types), None)


def store():
    if os.environ.get("CLIPBOARD_STATE", "data") != "data":
        return
    types = subprocess.run(["wl-paste", "--list-types"], capture_output=True, text=True, timeout=5).stdout.split("\n")
    if "x-kde-passwordManagerHint" in types:
        return
    kind = pick(types)
    if not kind:
        return
    mime, ext = kind
    data = subprocess.run(["wl-paste", "--no-newline", "--type", mime], capture_output=True, timeout=20).stdout
    if not data.strip() or len(data) > MAX_ONE:
        return
    DIR.mkdir(mode=0o700, exist_ok=True)
    path = DIR / f"{hashlib.sha256(data).hexdigest()[:32]}.{ext}"
    part = path.with_suffix(".part")
    part.write_bytes(data)
    part.replace(path)
    total = 0
    for n, p in enumerate(entries()):
        total += p.stat().st_size
        if n >= KEEP or total > MAX_ALL:
            p.unlink(missing_ok=True)
    print("changed", flush=True)


def listing():
    out = []
    for p in entries():
        item = {"id": p.name, "path": str(p), "image": p.suffix != ".txt", "size": p.stat().st_size}
        if not item["image"]:
            with p.open("rb") as f:
                item["text"] = f.read(8000).decode("utf-8", "ignore")
        out.append(item)
    print(json.dumps(out))


def entry(name):
    if not ID.fullmatch(name) or not (DIR / name).is_file():
        sys.exit(f"No entry {name!r}")
    return DIR / name


def copy(name):
    p = entry(name)
    mime = next((m for m, ext in IMAGES.items() if ext == p.suffix[1:]), "text/plain;charset=utf-8")
    with p.open("rb") as f:
        subprocess.run(["wl-copy", "--type", mime], stdin=f, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True)


if __name__ == "__main__":
    os.umask(0o077)
    match sys.argv[1:]:
        case ["watch"]:
            os.execvp("wl-paste", ["wl-paste", "--watch", sys.executable, os.path.abspath(__file__), "store"])
        case ["store"]:
            sys.stdin.buffer.read()  # wl-paste pipes one of the types in; the right one is fetched
            store()
        case ["list"]:
            listing()
        case ["copy", name]:
            copy(name)
        case ["delete", name]:
            entry(name).unlink()
        case ["clear"]:
            for p in entries():
                p.unlink(missing_ok=True)
        case _:
            sys.exit(__doc__)
