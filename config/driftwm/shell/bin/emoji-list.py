#!/usr/bin/env python3
"""Writes ~/.cache/driftwm-shell/emoji.tsv (emoji<TAB>name) for the launcher's Emoji tab,
from Python's own Unicode tables, so no emoji data has to ship with the shell."""
import os, unicodedata

out = os.path.expanduser("~/.cache/driftwm-shell/emoji.tsv")
os.makedirs(os.path.dirname(out), exist_ok=True)
ranges = [(0x1F600, 0x1F64F), (0x1F910, 0x1F9FF), (0x1F300, 0x1F5FF), (0x1F680, 0x1F6FF),
          (0x1FA70, 0x1FAFF), (0x2600, 0x26FF), (0x2700, 0x27BF), (0x1F900, 0x1F90F)]
seen, rows = set(), []
for a, b in ranges:
    for cp in range(a, b + 1):
        ch = chr(cp)
        try:
            name = unicodedata.name(ch)
        except ValueError:
            continue
        if unicodedata.category(ch) != "So" or ch in seen:
            continue
        seen.add(ch)
        rows.append(f"{ch}\t{name.lower()}")
open(out, "w").write("\n".join(rows) + "\n")
print(out, len(rows))
