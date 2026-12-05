#!/usr/bin/env python3
"""check-gate-logs.py — report gate-log schema issues, change reasons and preflight verdicts.

usage: python3 check-gate-logs.py <knowledge_folder>

Read-only: it never edits a log and always exits 0. Reads the frontmatter (the first `---`
block) of every log under <knowledge_folder>/logs/{prospect,retrospect,preflight}/. Prints:

  GATE_LOG_ISSUE <kind> <count>          one line per kind, 0 included
  GATE_LOG_ISSUE_PATH <kind> <relpath>   at most 20 per kind
  PROSPECT_CHANGES <code> <count>        codes on logs that carry aria_version
  PROSPECT_CHANGES_OTHER_SHARE <pct>     share of those codes that are `other`
  PREFLIGHT_VERDICT <token> <count>
  GATE_LOG_INFO legacy-sum-mismatch <count>

Rules (2.60.0 gate-log schema spec, D5):
  - every log: `sourcing_pass:` written inline is flagged (inline-sourcing); where the
    no_movement split is present it must sum (split-sum).
  - logs carrying an `aria_version:` line, any value including `unrecorded` ("new schema"):
    outcomes sum to candidates (outcome-sum); prospect `changes:` present (missing-changes),
    every code known (unknown-change-code), PROCEED <=> no codes (verdict-changes-mismatch);
    preflight fields present and valid (preflight-field) and verdict follows the rule
    (preflight-verdict-rule).
  - an older log whose outcomes do not sum is one info count, never a per-file issue.
"""
import os
import re
import sys

KINDS = ["inline-sourcing", "split-sum", "outcome-sum", "missing-changes", "unknown-change-code",
         "verdict-changes-mismatch", "preflight-field", "preflight-verdict-rule"]
CODES = ["falsified-premise", "weak-check", "missing-work", "wrong-target", "stale-source",
         "scope", "order", "other"]
PREFLIGHT_FIELDS = ["type", "date", "scope", "target", "model", "effort", "aria_version",
                    "checks", "verdict", "limits", "patterns_hit", "tags"]
VERDICTS = ["READY", "READY-WITH-LIMITS", "NOT-READY"]
PATH_CAP = 20


def frontmatter(text):
    lines = text.splitlines()
    if not lines or lines[0].strip() != "---":
        return None
    for i in range(1, len(lines)):
        if lines[i].strip() == "---":
            return lines[1:i]
    return None


def scalar(v):
    v = v.strip()
    if len(v) >= 2 and v[0] == v[-1] and v[0] in "\"'":
        v = v[1:-1]
    return v


def inline_map(v):
    """{a: 1, b: 2} -> dict; None when v is not an inline mapping."""
    v = v.strip()
    if not (v.startswith("{") and v.endswith("}")):
        return None
    out = {}
    for part in v[1:-1].split(","):
        if ":" in part:
            k, _, val = part.partition(":")
            out[k.strip()] = scalar(val)
    return out


def inline_list(v):
    v = v.strip()
    if not (v.startswith("[") and v.endswith("]")):
        return None
    return [scalar(x) for x in v[1:-1].split(",") if x.strip()]


def parse(lines):
    """A small YAML subset: top-level `key: value`, nested blocks by indent, inline {} and []."""
    root = {}
    stack = [(-1, root)]
    inline_keys = set()
    for raw in lines:
        if not raw.strip() or raw.lstrip().startswith("#"):
            continue
        indent = len(raw) - len(raw.lstrip(" "))
        line = raw.strip()
        if ":" not in line or line.startswith("- "):
            continue
        k, _, v = line.partition(":")
        k = k.strip()
        while stack and indent <= stack[-1][0]:
            stack.pop()
        parent = stack[-1][1]
        v = v.strip()
        if v == "":
            child = {}
            parent[k] = child
            stack.append((indent, child))
        else:
            m = inline_map(v)
            if m is not None:
                parent[k] = m
                if indent == 0:
                    inline_keys.add(k)
            else:
                parent[k] = v
    return root, inline_keys


def changes_codes(fm):
    """Codes on the `changes:` line (inline list, a trailing `# comment` allowed) or in a `- code`
    block under it; None when the field is absent."""
    for i, line in enumerate(fm):
        if not re.match(r"^changes:", line):
            continue
        v = re.sub(r"\s+#.*$", "", line.partition(":")[2]).strip()
        if v:
            return inline_list(v) or []
        codes = []
        for nxt in fm[i + 1:]:
            m = re.match(r"^\s+-\s+(\S+)", nxt)
            if not m:
                break
            codes.append(scalar(m.group(1)))
        return codes
    return None


def limits_stated(v):
    t = re.sub(r"\s+#.*$", "", v).strip() if isinstance(v, str) else ""
    return t.lower() not in ("", '""', "''", "[]", "none", "null", "~")


def as_int(v):
    try:
        return int(str(v).strip())
    except (TypeError, ValueError):
        return None


def mappings(d):
    yield d
    for v in d.values():
        if isinstance(v, dict):
            yield from mappings(v)


def outcome_mismatch(sp):
    """True when any block holding `candidates` has outcomes that do not sum to it."""
    for m in mappings(sp):
        c = as_int(m.get("candidates"))
        if c is None:
            continue
        parts = [as_int(v) for k, v in m.items() if k.startswith("upgraded_") or k == "no_movement"]
        if any(p is None for p in parts):
            continue
        if sum(parts) != c:
            return True
    return False


def split_mismatch(sp):
    for m in mappings(sp):
        if "no_movement_capability" in m and "no_movement_structural" in m:
            a, b, n = (as_int(m.get(x)) for x in
                       ("no_movement_capability", "no_movement_structural", "no_movement"))
            if None not in (a, b, n) and a + b != n:
                return True
    return False


def expected_verdict(checks, limits):
    vals = [str(v).strip().upper() for v in checks.values()]
    if "INVALID" in vals:
        return {"NOT-READY"}
    if "FAIL" in vals:
        return {"NOT-READY", "READY-WITH-LIMITS"} if limits else {"NOT-READY"}
    return {"READY"}


def main():
    if len(sys.argv) != 2:
        print("GATE_LOG_ISSUE unavailable 1")
        return
    kf = sys.argv[1]
    issues = {k: [] for k in KINDS}
    code_counts = {c: 0 for c in CODES}
    verdicts = {}
    legacy_sum = 0
    for kind_dir in ("prospect", "retrospect", "preflight"):
        d = os.path.join(kf, "logs", kind_dir)
        if not os.path.isdir(d):
            continue
        for name in sorted(os.listdir(d)):
            if not name.endswith(".md"):
                continue
            path = os.path.join(d, name)
            rel = os.path.relpath(path, kf)
            try:
                with open(path, encoding="utf-8", errors="replace") as fh:
                    fm = frontmatter(fh.read())
            except OSError:
                continue
            if fm is None:
                continue
            data, inline_keys = parse(fm)
            new = "aria_version" in data
            sp = data.get("sourcing_pass")
            if "sourcing_pass" in inline_keys:
                issues["inline-sourcing"].append(rel)
            if isinstance(sp, dict):
                if split_mismatch(sp):
                    issues["split-sum"].append(rel)
                if outcome_mismatch(sp):
                    if new:
                        issues["outcome-sum"].append(rel)
                    else:
                        legacy_sum += 1
            if kind_dir == "prospect" and new:
                codes = changes_codes(fm)
                if codes is None:
                    issues["missing-changes"].append(rel)
                else:
                    if any(c not in CODES for c in codes):
                        issues["unknown-change-code"].append(rel)
                    for c in codes:
                        if c in code_counts:
                            code_counts[c] += 1
                    v = str(data.get("overall_verdict", "")).strip()
                    if (v == "PROCEED" and codes) or (v == "PROCEED-WITH-CHANGES" and not codes):
                        issues["verdict-changes-mismatch"].append(rel)
            if kind_dir == "preflight":
                v = str(data.get("verdict", "")).strip()
                if v:
                    # Older logs hold free-text verdicts ("READY (bounded)"): one bucket, so each
                    # output line stays `<token> <count>`.
                    t = v if v in VERDICTS else "unclassified"
                    verdicts[t] = verdicts.get(t, 0) + 1
                if new:
                    checks = data.get("checks")
                    if any(f not in data for f in PREFLIGHT_FIELDS) or v not in VERDICTS \
                            or not isinstance(checks, dict):
                        issues["preflight-field"].append(rel)
                    elif v not in expected_verdict(checks, limits_stated(data.get("limits"))):
                        issues["preflight-verdict-rule"].append(rel)
    for k in KINDS:
        print(f"GATE_LOG_ISSUE {k} {len(issues[k])}")
        for p in issues[k][:PATH_CAP]:
            print(f"GATE_LOG_ISSUE_PATH {k} {p}")
    total = sum(code_counts.values())
    for c in CODES:
        print(f"PROSPECT_CHANGES {c} {code_counts[c]}")
    print(f"PROSPECT_CHANGES_OTHER_SHARE {round(100 * code_counts['other'] / total) if total else 0}")
    for v in sorted(verdicts):
        print(f"PREFLIGHT_VERDICT {v} {verdicts[v]}")
    print(f"GATE_LOG_INFO legacy-sum-mismatch {legacy_sum}")


if __name__ == "__main__":
    try:
        main()
    except Exception as e:  # report-only: never fail the caller
        print(f"GATE_LOG_ISSUE unavailable 1  # {type(e).__name__}")
    sys.exit(0)
