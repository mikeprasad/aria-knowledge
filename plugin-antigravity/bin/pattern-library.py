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


BOLD_RE = re.compile(r"^\*\*([^*]+?)\*\*:?\s*(.*)$")


def field_of(title):
    """'detect' / 'counter' / None for a section heading or bold label (2.60.1: older entries use
    inline **Label:** fields and the synonyms below)."""
    t = title.strip().rstrip(":").strip().lower()
    if t.startswith("detection") or t in ("when it fires", "trigger", "triggers", "trigger conditions"):
        return "detect"
    if t.startswith("counter") or t.startswith("do instead"):
        return "counter"
    return None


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
                section = field_of(s.group(1))
                continue
            f = FIRST_RE.match(line)
            if f:
                if cur["first"] is None:
                    cur["first"] = datetime.date.fromisoformat(f.group(1))
                continue
            b = BOLD_RE.match(line)
            if b and field_of(b.group(1)):
                section = field_of(b.group(1))
                rest = b.group(2).strip()
                if rest and not cur[section]:
                    cur[section] = rest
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
            v = re.sub(r"\s+#.*$", "", m.group(1)).strip()   # a template comment may trail the list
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
    write_atomic(path, head + "".join(body))   # per-process temp: concurrent rebuilds do not collide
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


LOCK_WAIT = 5.0
DESTINATIONS = ("rules/retrospect-patterns.md", "rules/prospect-patterns.md")
FOOTER = "## Archived candidates"
DEST_RE = re.compile(r"^destination:\s*(\S+)\s*$")


class LockBusy(Exception):
    pass


def locked(kf):
    """Exclusive lock on rules/.pattern-candidates.lock (not the candidates file: every write
    replaces that file, so its inode changes and a lock on it would not exclude the next process)."""
    import fcntl
    path = os.path.join(kf, "rules", ".pattern-candidates.lock")
    fh = open(path, "a")
    wait = float(os.environ.get("ARIA_PL_LOCK_WAIT", LOCK_WAIT))
    end = time.time() + wait
    while True:
        try:
            fcntl.flock(fh, fcntl.LOCK_EX | fcntl.LOCK_NB)
            return fh
        except OSError:
            if time.time() >= end:
                fh.close()
                raise LockBusy()
            time.sleep(0.1)


def write_atomic(path, text):
    tmp = f"{path}.tmp{os.getpid()}"
    with open(tmp, "w", encoding="utf-8") as fh:
        fh.write(text)
    os.replace(tmp, path)


def split_candidates(text):
    """(preamble, [(name, block)], footer) — blocks run from one entry heading to the next."""
    lines = text.split("\n")
    # An entry appended below the footer (a gate appends at the end of the file) is still an
    # entry: only non-entry lines that follow the footer heading belong to the footer.
    pre, blocks, footer, cur, in_footer = [], [], [], None, False
    for line in lines:
        if line.strip() == FOOTER:
            in_footer, cur = True, None
            footer.append(line)
            continue
        m = ENTRY_RE.match(line)
        if m:
            cur = [m.group(1), [line]]
            blocks.append(cur)
        elif cur:
            cur[1].append(line)
        elif in_footer:
            footer.append(line)
        else:
            pre.append(line)
    return pre, [(n, "\n".join(b).rstrip("\n") + "\n") for n, b in blocks], footer


def join_candidates(pre, blocks, footer):
    text = "\n".join(pre).rstrip("\n") + "\n\n" + "\n".join(b for _, b in blocks)
    if footer:
        text = text.rstrip("\n") + "\n\n" + "\n".join(footer).rstrip("\n") + "\n"
    return text


def citing_logs(kf):
    """{name: set(log paths)} over every gate log."""
    out = {}
    for d in LOG_DIRS:
        for path in glob.glob(os.path.join(kf, "logs", d, "*.md")):
            try:
                for n in patterns_hit(path):
                    out.setdefault(n, set()).add(os.path.realpath(path))
            except OSError:
                continue
    return out


def destination(block):
    for line in block.splitlines():
        m = DEST_RE.match(line.strip())
        if m:
            return m.group(1) if m.group(1) in DESTINATIONS else None
    return None


def promote(kf, log_path):
    cf = os.path.join(kf, "rules", "pattern-candidates.md")
    if not os.path.exists(cf):
        return
    trigger = os.path.realpath(log_path)
    names = set(patterns_hit(log_path))
    with locked(kf):
        with open(cf, encoding="utf-8") as fh:
            pre, blocks, footer = split_candidates(fh.read())
        cites = citing_logs(kf)
        keep = []
        for name, block in blocks:
            dest = destination(block)
            if name in names and dest and cites.get(name, set()) - {trigger}:
                lib = os.path.join(kf, dest)
                old = open(lib, encoding="utf-8").read() if os.path.exists(lib) else ""
                if name not in heading_names(lib):
                    write_atomic(lib, old.rstrip("\n") + "\n\n" + block)
                print(f"PATTERN_PROMOTED {name} {dest}")
            else:
                keep.append((name, block))
        if len(keep) != len(blocks):
            write_atomic(cf, join_candidates(pre, keep, footer))


def maintain(kf, now):
    cf = os.path.join(kf, "rules", "pattern-candidates.md")
    if not os.path.exists(cf):
        return
    with locked(kf):
        with open(cf, encoding="utf-8") as fh:
            pre, blocks, footer = split_candidates(fh.read())
        cites = citing_logs(kf)
        old = now - datetime.timedelta(days=LOW_USE_AGE_DAYS)
        rel = f"archive/pattern-candidates/{now.strftime('%Y-%m')}.md"
        keep, moved = [], []
        for name, block in blocks:
            f = next((FIRST_RE.match(l) for l in block.splitlines() if FIRST_RE.match(l)), None)
            first = datetime.date.fromisoformat(f.group(1)) if f else None
            if first and first < old and len(cites.get(name, set())) <= 1:
                moved.append((name, block))
            else:
                keep.append((name, block))
        if not moved:
            return
        ar = os.path.join(kf, rel)
        os.makedirs(os.path.dirname(ar), exist_ok=True)
        prior = open(ar, encoding="utf-8").read() if os.path.exists(ar) else ""
        write_atomic(ar, (prior.rstrip("\n") + "\n\n" if prior else "") + "\n".join(b for _, b in moved))
        footer = [l for l in footer if l.strip()] or [FOOTER]
        footer = footer + [f"- {n} → {rel} ({now.isoformat()})" for n, _ in moved]
        write_atomic(cf, join_candidates(pre, keep, footer))
        for n, _ in moved:
            print(f"PATTERN_ARCHIVED {n} {rel}")


def main(argv):
    if len(argv) < 3:
        sys.exit(__doc__)
    kf, cmd, rest = argv[1], argv[2], argv[3:]
    now, cap, if_stale = datetime.date.today(), CAP_BYTES, False
    log_arg = None
    i = 0
    while i < len(rest):
        a = rest[i]
        if a == "--now":
            now = datetime.date.fromisoformat(rest[i + 1]); i += 1
        elif a == "--cap":
            cap = int(rest[i + 1]); i += 1
        elif a == "--if-stale":
            if_stale = True
        elif cmd == "promote" and log_arg is None and not a.startswith("--"):
            log_arg = a
        else:
            sys.exit(f"pattern-library.py: unknown argument {a}")
        i += 1
    if cmd == "core":
        core(kf, now, if_stale, cap)
    elif cmd == "report":
        report(kf, now)
    elif cmd in ("promote", "maintain"):
        try:
            if cmd == "promote":
                if not log_arg:
                    sys.exit("pattern-library.py: promote needs a log path")
                promote(kf, log_arg)
            else:
                maintain(kf, now)
        except LockBusy:
            print("pattern-library: lock busy, skipped")
    else:
        sys.exit(f"pattern-library.py: unknown command {cmd}")


if __name__ == "__main__":
    main(sys.argv)
