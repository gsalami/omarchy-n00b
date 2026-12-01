#!/usr/bin/env python3
"""Adds or removes the «n00b Modus» row in ~/.config/omarchy/extensions/omarchy-menu.jsonc."""
import os, re, sys
from pathlib import Path

path = Path.home() / ".config/omarchy/extensions/omarchy-menu.jsonc"
bin_path = Path.home() / ".local/bin/omarchy-n00b"
MARK = "// omarchy-n00b"
entry = (f'  "n00b": {{"icon":"󰍽","label":"n00b Modus","action":"{bin_path} toggle",'
         f'"checked":"{bin_path} status","description":"Maus statt Tastatur: freie Fenster, Titelleisten, Dock"}}{{comma}} {MARK}\n')

text = path.read_text() if path.exists() else "{\n}\n"
lines = [l for l in text.splitlines(keepends=True) if MARK not in l]
if sys.argv[1:] == ["add"]:
    # Insert first, right after the opening brace; a comma only when other entries follow.
    opening = next(i for i, l in enumerate(lines) if l.strip().startswith("{"))
    others = any(l.strip().startswith('"') for l in lines)
    lines.insert(opening + 1, entry.replace("{comma}", "," if others else ""))
path.parent.mkdir(parents=True, exist_ok=True)
cp = path.with_suffix(".jsonc.bak-n00b")
if not cp.exists() and path.exists():
    cp.write_text(text)
path.write_text("".join(lines))
