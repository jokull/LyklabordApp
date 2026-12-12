# Correction readiness before space

Space must see an eligible correction for the exact pending token. A result
that appears after space is too late, even when its decoder time is small.
Never wait synchronously for the engine on the space-key path, and never
apply a stale correction to a different token to hide a missed deadline.

## Budgets

These are engineering targets, not measured human-perception constants.

| Boundary | Budget | Enforcement |
|---|---|---|
| Key action handler | p95 <5 ms | Existing host last-mile gate |
| Engine work on ordinary input | target p95 ≤10 ms; each pass <30 ms | Release bench and long-token tests; measure device separately |
| Final-letter action → eligible published correction | ≤30 ms in the paced case | New last-mile deadline gate; checks exact token and actual publication timestamp |
| Final letter → space in the paced case | 50 ms (20 keys/sec) | Actual queues run between letters; final document must be corrected |
| Device request → publish | initial target p95 ≤30 ms, p99 ≤50 ms | Opt-in publication journal; `latency_report.py --gate` requires 100 published samples per build |

The broader host request gates remain p95 <60 ms, maximum <120 ms, and
backlog drain <100 ms. Those catch stalls across the whole harness; they do
not replace the 30 ms final-letter deadline. The host delivery queue omits
UIKit, SwiftUI, text replacements, emoji, learning-log flushes, and recording
overhead. A host pass does not establish the device publication budget.

Run optimized code for performance comparisons. Developer is currently a debug
configuration. Keep build mode, device, artifacts, personal-model snapshot,
recording state, and thermal conditions fixed; compare several runs. One
build's recordings cannot establish a build-to-build regression.

```sh
swift run -c release --package-path Packages/TypeEngine type-repl bench
swift run -c release --package-path Packages/TypeEngine type-repl last-mile
```

## A policy change can look like a slow result

Before the adjacent-transposition fix, this synthetic example reproduced
“type, space misses correction, delete space, correction arms” even with
deterministic search and no queued backlog:

```sh
printf ':tap t 0 0\n:tap e 0 0\n:tap h 0 0\n:why\n \n:backspace\n:why\n:quit\n' |
  Packages/TypeEngine/.build/release/type-repl --limit 4 --deterministic
```

Centered taps raised the correction margin, so `teh` offered `the` without
arming it. Committing the word cleared the pending touch record. Deleting
space reopened `teh` without taps, so `the` armed. The new rule exempts
exactly one adjacent swap from the touch margin multiplier: key positions
do not establish intended key order. The ordinary transposition cost,
ranking margin, typicality, and valid-word guards still apply. The scenario
now asserts `the ` after the **first** space, including in the paced harness.
Other touch-policy discontinuities still need investigation. The earlier
investigation in [tap-veto-centred-slips](../research/tap-veto-centred-slips.md)
documents the same mechanism for adjacent-key slips.

Do not globally lower confidence thresholds or discard touch evidence based
on this example. That can rewrite deliberately typed unknown words. Any
policy experiment needs touch-aware positive and negative examples: confirmed
repairs alongside names, slang, technical words, and words kept as typed.

## Use everyday recordings as discovery data

```sh
bash tools/session-analyzer/pull.sh <device-udid>
python3 tools/session-analyzer/dogfood_metrics.py \
  --output tools/session-analyzer/sessions/dogfood-metrics.json
python3 tools/session-analyzer/replay.py
python3 tools/session-analyzer/rearm_probe.py
```

The report groups engine percentiles by extension build, counts slow passes,
and points to short space/delete/rearm sequences by local filename and line.
It contains no context, token, or suggestion text. Raw recordings, cue
locators, replay pages, and derived cases stay in the ignored `sessions/`
directory. No service or SDK is involved.

`rearm_probe.py` reconstructs the available per-letter taps and compares the
same context with and without them. Detailed traces contain private text and
stay under `sessions/`; the summary contains source pointers and gate names.
This isolates touch sensitivity but is not an exact session replay: prior
language state, personal learning, long presses, and field history are absent.
On the original 11 cues, five minimized probes armed only without taps.
None of the 11 was an adjacent swap, so the new swap fix does not claim to
resolve those observed episodes.

Review each cue in the private replay before assigning a cause. Separate
candidate discovery, ranking, touch/policy veto, and late publication.
Space removal is inferred from context transitions; it does not prove a
physical backspace or the user's intended word. The capture timestamps mark
engine completion, not input or visible publication. Repeated refreshes are
collapsed to their last decision, and separate segments are never joined.

For each confirmed issue, minimize it to a synthetic scenario with final-text
assertions and retain the real case locally. Evaluate proposed changes on
both confirmed repairs and kept-as-typed negatives. Everyday capture has no
authoritative full-document timeline, so it must not automatically populate
the confirmed-intent corpus or train the keyboard from guessed intentions.

## On-device publication timing

With the existing Developer recording toggle on, standard-field passes now
also produce `Documents/diagnostics/autocomplete-latency.jsonl` in the App
Group. It contains build identity, durations, publication/discard status, and
whether the published result carries an autocorrect candidate. It contains no
typed text, candidate text, key identity, host app, or user identifier. It is
bounded to roughly 1 MB, encoded and written on a utility queue, and compiled
out of ordinary Debug and Release along with the recorder. The production
binary check verifies that boundary. There is no upload or additional SDK.

```sh
xcrun devicectl device copy from --device <device-udid> \
  --domain-type appGroupDataContainer --domain-identifier group.is.solberg.lyklabord \
  --source Documents/diagnostics/autocomplete-latency.jsonl \
  --destination tools/session-analyzer/sessions/autocomplete-latency.jsonl
python3 tools/session-analyzer/latency_report.py \
  tools/session-analyzer/sessions/autocomplete-latency.jsonl --gate
```

The clock begins in the synchronous autocomplete adapter, before its Task,
and ends after main-queue suggestion-state publication. Stages cover Task
wait, recording-snapshot preparation, engine-queue wait, engine computation,
other service work (including recorder encoding, learning flush and bridge),
and delivery. Discarded results are reported separately and cannot make the
publication percentiles look faster. The schema and timestamp arithmetic have
standalone tests; the publication callback is tested on iOS.

This measures request-to-state publication, not the earlier key-to-request
interval or the frame when the spacebar actually paints. It also does not
prove that a particular space press applied the result. Existing raw captures
predate this journal and cannot retroactively supply these measurements.
