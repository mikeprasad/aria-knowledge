#!/usr/bin/env python3
"""pattern-library.py — maintain the gate pattern libraries (2.60.0 spec C, D1).

usage: python3 pattern-library.py <knowledge_folder> core [--if-stale] [--now YYYY-MM-DD]
       python3 pattern-library.py <knowledge_folder> report [--now YYYY-MM-DD]

  core    writes <kf>/rules/pattern-core.md: the canonical entries most cited by gate logs dated
          in the last 90 days, highest first (ties by name), each as `## <name>`, `Cited: <n> in
          90 days`, the first Detection-cues line and the first Counter-discipline line (each cut to 160
          characters), stopping
          before the file would exceed 40,000 bytes. --if-stale rebuilds only when the file is
          missing or at least 7 days old.
  report  prints PATTERN_CORE_ENTRIES, PATTERN_CANDIDATES, PATTERN_LOW_USE (canonical entries
          cited at most once and first identified more than 120 days ago) and
          PATTERN_CITED_OUTSIDE_CORE (percent of canonical citations in the last 30 days whose
          name is not in the current core).

Canonical entries are the `## name` / `### name` kebab-case headings of <kf>/rules/*-patterns.md.
Citations are the names in a log's `patterns_hit:` (inline [a, b] or a `- a` block), counted for
logs under <kf>/logs/{prospect,retrospect,preflight}/, dated by the YYYY-MM-DD filename prefix.
--now and --cap exist for tests. Reads only, except the core file it writes.
"""
import datetime
import glob
import os
import re
import sys
import time

WINDOW_DAYS = 90
RECENT_DAYS = 30
LOW_USE_AGE_DAYS = 120
STALE_DAYS = 7
CAP_BYTES = 40000
# 2.60.0 AC5 backtest (core built 2026-11-02, scored on citations 2026-11-03..12-03): full first
# lines fit 71 entries in the cap and covered 42%; cut to 160 characters, 111 entries covered 54%.
# The 90-day window was not the lever (41-44% from 30 to 365 days).
CUE_CHARS = 160
ENTRY_RE = re.compile(r"^#{2,3} `?([a-z0-9]+(?:-[a-z0-9]+)+)`?\s*$")
FIRST_RE = re.compile(r"^\*\*First identified:\*\*\s*(\d{4}-\d{2}-\d{2})")
SECTION_RE = re.compile(r"^#{2,4} +(.*?)\s*$")
LOG_DIRS = ("prospect", "retrospect", "preflight")


def parse_library(path):
    """{name: {"first": date|None, "detect": str, "counter": str}} for one library file."""
    out, cur, section = {}, None, None
    with open(path, encoding="utf-8", errors="replace") as fh:
        for raw in fh:
            line = raw.rstrip("\n")
            m = ENTRY_RE.match(line)
            if m:
                cur = out.setdefault(m.group(1), {"first": None, "detect": "", "counter": ""})
                section = None
                continue
            if cur is None:
                continue
            s = SECTION_RE.match(line)
            if s:
                title = s.group(1).lower()
                section = "detect" if title.startswith("detection") else \
                    "counter" if title.startswith("counter") else None
                continue
            f = FIRST_RE.match(line)
            if f and cur["first"] is None:
                cur["first"] = datetime.date.fromisoformat(f.group(1))
                continue
            text = line.strip()
            if section and text and not cur[section]:
                cur[section] = re.sub(r"^[-*]\s+", "", text)
    return out


def canonical(kf):
    entries = {}
    for path in sorted(glob.glob(os.path.join(kf, "rules", "*-patterns.md"))):
        for name, e in parse_library(path).items():
            entries.setdefault(name, e)
    return entries


def patterns_hit(path):
    with open(path, encoding="utf-8", errors="replace") as fh:
        lines = fh.read().splitlines()
    if not lines or lines[0].strip() != "---":
        return []
    names, block = [], False
    for line in lines[1:]:
        if line.strip() == "---":
            break
        if block:
            m = re.match(r"^\s+-\s+`?([^`\s]+)`?\s*$", line)
            if m:
                names.append(m.group(1))
                continue
            block = False
        m = re.match(r"^patterns_hit:\s*(.*)$", line)
        if m:
            v = m.group(1).strip()
            if v.startswith("[") and v.endswith("]"):
                names += [x.strip().strip("`'\"") for x in v[1:-1].split(",") if x.strip()]
            elif v == "":
                block = True
    return names


def citations(kf):
    """[(date, name)] for every name cited by every dated gate log."""
    out = []
    for d in LOG_DIRS:
        for path in glob.glob(os.path.join(kf, "logs", d, "*.md")):
            m = re.match(r"(\d{4}-\d{2}-\d{2})", os.path.basename(path))
            if not m:
                continue
            try:
                date = datetime.date.fromisoformat(m.group(1))
                names = patterns_hit(path)
            except (ValueError, OSError):
                continue
            out += [(date, n) for n in names]
    return out


def counts(cites, names, since, until):
    c = {}
    for date, n in cites:
        if n in names and since < date <= until:
            c[n] = c.get(n, 0) + 1
    return c


def cue(text):
    return text if len(text) <= CUE_CHARS else text[:CUE_CHARS - 1].rstrip() + "\u2026"


def core(kf, now, if_stale, cap):
    path = os.path.join(kf, "rules", "pattern-core.md")
    if if_stale and os.path.exists(path) and time.time() - os.path.getmtime(path) < STALE_DAYS * 86400:
        print(f"PATTERN_CORE fresh {path}")
        return
    entries = canonical(kf)
    c = counts(citations(kf), entries, now - datetime.timedelta(days=WINDOW_DAYS), now)
    head = (f"<!-- generated by scripts/pattern-library.py core — canonical patterns most cited in the "
            f"{WINDOW_DAYS} days ending {now.isoformat()}; do not edit, rebuild instead -->\n\n")
    body, size, n = [], len(head.encode()), 0
    for name in sorted(c, key=lambda k: (-c[k], k)):
        e = entries[name]
        block = (f"## {name}\nCited: {c[name]} in {WINDOW_DAYS} days\n"
                 f"Detect: {cue(e['detect'])}\nCounter: {cue(e['counter'])}\n\n")
        if size + len(block.encode()) > cap:
            break
        body.append(block)
        size += len(block.encode())
        n += 1
    tmp = path + ".tmp"
    with open(tmp, "w", encoding="utf-8") as fh:
        fh.write(head + "".join(body))
    os.replace(tmp, path)
    print(f"PATTERN_CORE wrote {n} entries, {size} bytes")


def heading_names(path):
    if not os.path.exists(path):
        return set()
    with open(path, encoding="utf-8", errors="replace") as fh:
        return {m.group(1) for m in map(ENTRY_RE.match, fh.read().splitlines()) if m}


def report(kf, now):
    entries = canonical(kf)
    cites = citations(kf)
    core_names = heading_names(os.path.join(kf, "rules", "pattern-core.md"))
    cand = heading_names(os.path.join(kf, "rules", "pattern-candidates.md"))
    alltime = counts(cites, entries, datetime.date.min, now)
    old = now - datetime.timedelta(days=LOW_USE_AGE_DAYS)
    low = sum(1 for k, e in entries.items() if alltime.get(k, 0) <= 1 and e["first"] and e["first"] < old)
    recent = counts(cites, entries, now - datetime.timedelta(days=RECENT_DAYS), now)
    total = sum(recent.values())
    outside = sum(v for k, v in recent.items() if k not in core_names)
    print(f"PATTERN_CORE_ENTRIES {len(core_names)}")
    print(f"PATTERN_CANDIDATES {len(cand)}")
    print(f"PATTERN_LOW_USE {low}")
    print(f"PATTERN_CITED_OUTSIDE_CORE {round(100 * outside / total) if total else 0}")


def main(argv):
    if len(argv) < 3:
        sys.exit(__doc__)
    kf, cmd, rest = argv[1], argv[2], argv[3:]
    now, cap, if_stale = datetime.date.today(), CAP_BYTES, False
    i = 0
    while i < len(rest):
        a = rest[i]
        if a == "--now":
            now = datetime.date.fromisoformat(rest[i + 1]); i += 1
        elif a == "--cap":
            cap = int(rest[i + 1]); i += 1
        elif a == "--if-stale":
            if_stale = True
        else:
            sys.exit(f"pattern-library.py: unknown argument {a}")
        i += 1
    if cmd == "core":
        core(kf, now, if_stale, cap)
    elif cmd == "report":
        report(kf, now)
    else:
        sys.exit(f"pattern-library.py: unknown command {cmd}")


if __name__ == "__main__":
    main(sys.argv)
