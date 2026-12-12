#!/usr/bin/env python3
"""kb-only friction analysis for dogfood segments.

Reconstructs, from the per-pass `window` tail, what happened to every applied
autocorrect, every committed word, every suggestion tap, and every deletion
run. Output: markdown on stdout.
"""
import collections
import glob
import json
import os
import re
import statistics
import sys

SESS = sys.argv[1] if len(sys.argv) > 1 else "sessions"
MIN_BUILD_TS = float(os.environ.get("MIN_T", "0"))
DELIM = " \n\t.,!?;:)(\"'„“”…-"
WORD_RE = re.compile(r"[^\s.,!?;:()\"'„“”…\-]+$")


def last_token(w):
    m = WORD_RE.search(w)
    return m.group(0) if m else ""


def ends_delim(w):
    return bool(w) and w[-1] in DELIM


def load():
    files = sorted(glob.glob(os.path.join(SESS, "dogfood-*-kb.jsonl")),
                   key=lambda f: int(os.path.basename(f).split("-")[1]))
    for f in files:
        rows = []
        for line in open(f, encoding="utf-8"):
            try:
                r = json.loads(line)
            except Exception:
                continue
            if r.get("t", 0) < MIN_BUILD_TS:
                continue
            rows.append(r)
        if rows:
            yield os.path.basename(f), rows


def bar_entry(bar, pred):
    for b in bar or []:
        if pred(b):
            return b
    return None


def anchor_of(prefix):
    return prefix[-24:]


def token_after_anchor(window, anchor):
    """Return (token, committed) for the word that follows `anchor` in window."""
    if not anchor:
        idx = 0
    else:
        idx = window.rfind(anchor)
        if idx < 0:
            return None, False
        idx += len(anchor)
    rest = window[idx:]
    m = re.match(r"[^\s.,!?;:()\"'„“”…\-]*", rest)
    tok = m.group(0) if m else ""
    committed = len(rest) > len(tok)
    return tok, committed


def analyze():
    ac_events = []          # dicts
    reverts = []
    stale = 0
    misses = []
    taps = []
    bursts = []
    whiplash = 0
    whiplash_examples = []
    slow = []
    segments = 0
    passes = 0
    defensive_taps = []
    double_space = 0
    for fname, rows in load():
        segments += 1
        passes += len(rows)
        n = len(rows)
        # --- deletion runs
        run = []
        for i in range(1, n):
            w, pw = rows[i].get("window", ""), rows[i - 1].get("window", "")
            if len(w) < len(pw) and pw.startswith(w):
                run.append(i)
            else:
                if len(run) >= 6 and rows[run[-1]]["t"] - rows[run[0]]["t"] < 4:
                    bursts.append((fname, run[0], len(run), rows[run[0] - 1].get("window", "")[-60:],
                                   rows[run[-1]].get("window", "")[-30:]))
                run = []
        # --- pIS whiplash (skip first 3 passes)
        for i in range(4, n):
            a, b = rows[i - 1].get("pIS"), rows[i].get("pIS")
            if a is not None and b is not None and abs(a - b) > 0.35:
                whiplash += 1
                if len(whiplash_examples) < 12:
                    whiplash_examples.append((fname, i, a, b, rows[i].get("window", "")[-70:]))
        # --- slow passes
        for i, r in enumerate(rows):
            if (r.get("durationMs") or 0) >= 50:
                slow.append((fname, i, round(r["durationMs"]), len(r.get("window", "")), r.get("window", "")[-40:]))
        # --- per pass events
        for i, r in enumerate(rows):
            ap = r.get("applied") or {}
            kind = ap.get("kind")
            w = r.get("window", "")
            prev = rows[i - 1] if i else None
            pw = prev.get("window", "") if prev else ""
            if kind == "stale-skip":
                stale += 1
            if kind == "literal-revert":
                reverts.append((fname, i, ap.get("text"), pw[-60:], w[-60:]))
            if kind == "tap":
                lit = last_token(pw)
                vb = bar_entry(prev.get("bar") if prev else [], lambda b: b.get("vb"))
                ac = bar_entry(prev.get("bar") if prev else [], lambda b: b.get("ac"))
                taps.append((fname, i, ap.get("text"), lit, ac["text"] if ac else None))
                if vb and ap.get("text") == vb["text"] and ac:
                    defensive_taps.append((fname, i, ap.get("text"), ac["text"], ac.get("conf")))
            if kind == "autocorrect" and prev is not None:
                X = ap.get("text", "")
                vb = bar_entry(prev.get("bar"), lambda b: b.get("vb"))
                acb = bar_entry(prev.get("bar"), lambda b: b.get("ac"))
                W = vb["text"] if vb else last_token(pw)
                conf = acb.get("conf") if acb else None
                # locate X at end of w
                stripped = w.rstrip(DELIM)
                if not stripped.endswith(X):
                    # window may not reflect yet; try next pass
                    continue
                prefix = stripped[: len(stripped) - len(X)]
                anchor = anchor_of(prefix)
                outcome = "kept"
                R = None
                deleted_into = False
                repeat = False
                j_end = min(n, i + 25)
                for j in range(i + 1, j_end):
                    rj = rows[j]
                    if rj["t"] - r["t"] > 30:
                        break
                    tok, committed = token_after_anchor(rj.get("window", ""), anchor)
                    if tok is None:
                        break
                    if not deleted_into:
                        if len(tok) < len(X) and not X.startswith(tok) or (len(tok) < len(X) and X.startswith(tok) and len(rj.get("window", "")) < len(w)):
                            deleted_into = True
                        elif len(tok) < len(X):
                            deleted_into = True
                        continue
                    # after deletion: wait for the token to be committed
                    if committed and tok:
                        R = tok
                        apj = (rj.get("applied") or {}).get("kind")
                        if apj == "autocorrect" and (rj.get("applied") or {}).get("text") == X:
                            repeat = True
                        break
                if deleted_into:
                    if R is None:
                        outcome = "deleted-unresolved"
                    elif R == W:
                        outcome = "undone→literal"
                    elif R == X:
                        outcome = "repeat-corrected" if repeat else "re-accepted"
                    elif R.lower() == W.lower():
                        outcome = "undone→literal(case)"
                    else:
                        outcome = "undone→other"
                ac_events.append(dict(f=fname, i=i, W=W, X=X, R=R, conf=conf, outcome=outcome,
                                      ctx=pw[-50:], pIS=prev.get("pIS")))
            # --- committed-without-correction then retyped (MISS)
            if kind == "none" and prev is not None and ends_delim(w) and not ends_delim(pw) \
                    and w.startswith(pw) and len(w) == len(pw) + 1:
                W = last_token(pw)
                if len(W) < 2:
                    continue
                prefix = pw[: len(pw) - len(W)]
                anchor = anchor_of(prefix)
                bar = prev.get("bar") or []
                acb = bar_entry(bar, lambda b: b.get("ac"))
                deleted_into = False
                R = None
                for j in range(i + 1, min(n, i + 25)):
                    rj = rows[j]
                    if rj["t"] - r["t"] > 30:
                        break
                    tok, committed = token_after_anchor(rj.get("window", ""), anchor)
                    if tok is None:
                        break
                    if not deleted_into:
                        if len(tok) < len(W):
                            deleted_into = True
                        continue
                    if committed and tok:
                        R = tok
                        break
                if deleted_into and R and R != W and not R.startswith(W):
                    offered = bar_entry(bar, lambda b: b.get("text") == R)
                    misses.append(dict(f=fname, i=i, W=W, R=R, offered=bool(offered),
                                       conf=offered.get("conf") if offered else None,
                                       ac=acb["text"] if acb else None, ctx=pw[-50:]))
    return locals()


def pct(a, b):
    return f"{100.0 * a / b:.1f}%" if b else "n/a"


def main():
    d = analyze()
    ac = d["ac_events"]
    out = []
    P = out.append
    P(f"# Dogfood kb-log friction report\n")
    P(f"segments {d['segments']}, passes {d['passes']}\n")
    P("## Autocorrect outcomes\n")
    oc = collections.Counter(e["outcome"] for e in ac)
    P(f"applied autocorrects analysed: {len(ac)}\n")
    for k, v in oc.most_common():
        P(f"- {k}: {v} ({pct(v, len(ac))})")
    bad = [e for e in ac if e["outcome"].startswith("undone") or e["outcome"] == "repeat-corrected"]
    P(f"\nrejected (undone→*, repeat): {len(bad)} = {pct(len(bad), len(ac))} of applied\n")
    # confidence
    def confs(es):
        xs = [e["conf"] for e in es if e["conf"] is not None]
        return (round(statistics.median(xs), 3), round(min(xs), 3)) if xs else None
    P(f"conf median/min kept: {confs([e for e in ac if e['outcome']=='kept'])}; rejected: {confs(bad)}\n")
    lowconf = sorted([e for e in bad if e["conf"] is not None], key=lambda e: e["conf"])[:15]
    P("lowest-confidence rejected corrections:\n")
    for e in lowconf:
        P(f"- conf {e['conf']:.3f} `{e['W']}` → `{e['X']}` → retyped `{e['R']}` ({e['outcome']}) … `{e['ctx']}`")
    P("\n### Recurring rejected pairs (W→X : count)\n")
    pairs = collections.Counter((e["W"], e["X"]) for e in bad)
    for (w, x), c in pairs.most_common(40):
        rs = collections.Counter(e["R"] for e in bad if e["W"] == w and e["X"] == x)
        P(f"- `{w}` → `{x}` ×{c}; retyped as {dict(rs)}")
    P("\n### Repeat corrections (same literal corrected again right after undo)\n")
    for e in [e for e in ac if e["outcome"] == "repeat-corrected"]:
        P(f"- {e['f'][:30]} #{e['i']} `{e['W']}`→`{e['X']}` conf {e['conf']} … `{e['ctx']}`")
    P("\n### All rejected corrections (chronological, last 80)\n")
    for e in bad[-80:]:
        P(f"- {e['f'][8:18]} #{e['i']} `{e['W']}` → `{e['X']}` → `{e['R']}` [{e['outcome']}] conf {e['conf'] and round(e['conf'],3)} pIS {e['pIS']} … `{e['ctx']}`")
    P("\n## Literal reverts (reserved slot taps)\n")
    for r in d["reverts"]:
        P(f"- {r[0][8:18]} #{r[1]} `{r[2]}` before `{r[3]}` after `{r[4]}`")
    P(f"\nstale skips: {d['stale']}\n")
    P("## Misses: committed uncorrected, then backspaced and retyped\n")
    ms = d["misses"]
    P(f"total {len(ms)}; offered-in-bar {sum(1 for m in ms if m['offered'])}; absent {sum(1 for m in ms if not m['offered'])}\n")
    mp = collections.Counter((m["W"], m["R"], m["offered"]) for m in ms)
    for (w, r, off), c in mp.most_common(60):
        P(f"- `{w}` → `{r}` ×{c} {'OFFERED' if off else 'absent'}")
    P("\n## Suggestion taps\n")
    tp = d["taps"]
    P(f"taps {len(tp)}; defensive verbatim taps (tapped own literal while an autocorrect was armed): {len(d['defensive_taps'])}\n")
    for t in d["defensive_taps"]:
        P(f"- {t[0][8:18]} #{t[1]} kept `{t[2]}` instead of armed `{t[3]}` (conf {t[4] and round(t[4],3)})")
    saved = [len(t[2]) - len(t[3]) for t in tp if t[2] and t[3] is not None]
    if saved:
        P(f"\nchars gained per tap: median {statistics.median(saved)}, ≤0 chars (correction-only taps): {sum(1 for s in saved if s<=0)}")
    P("\n## Deletion bursts (≥6 consecutive shrink passes within 4 s)\n")
    P(f"count {len(d['bursts'])} ({1000*len(d['bursts'])/d['passes']:.2f} per 1000 passes)\n")
    for b in d["bursts"][-40:]:
        P(f"- {b[0][8:18]} #{b[1]} len {b[2]}: `{b[3]}` ⇒ `{b[4]}`")
    P(f"\n## Lane whiplash (|ΔpIS|>0.35 after pass 3): {d['whiplash']}\n")
    for e in d["whiplash_examples"]:
        P(f"- {e[0][8:18]} #{e[1]} {e[2]}→{e[3]} `{e[4]}`")
    P(f"\n## Slow passes ≥50 ms: {len(d['slow'])}\n")
    for s in d["slow"]:
        P(f"- {s[0][8:18]} #{s[1]} {s[2]} ms, window len {s[3]} `{s[4]}`")
    print("\n".join(out))


if __name__ == "__main__":
    main()
