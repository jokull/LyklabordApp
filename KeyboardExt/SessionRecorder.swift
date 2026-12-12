#if DEVELOPER_RECORDING && DEBUG
//
//  SessionRecorder.swift
//  LyklabordKeyboard
//
//  DEV-MODE typing-session recorder (keyboard-extension half). Captures the
//  ground-truth signal the headless harness and eval corpus can't: what the
//  engine actually offered, applied, and saw the finger do, per real
//  `suggestions()` pass — merged offline (tools/session-analyzer) against the
//  app's authoritative full-text timeline to classify autocorrect misses.
//
//  Compiled ONLY with DEVELOPER_RECORDING && DEBUG (Developer configuration).
//  There are two explicit opt-ins: the foreground recording pad, or everyday
//  developer capture across apps. Both exclude non-standard fields. Everyday
//  capture is local-only, bounded to 160 characters before / 80 after the
//  cursor, and rotates at 5 minutes / 4 MB with a rolling ~100 MB budget.
//  Release and ordinary Debug binaries contain none of this recorder.
//  The extension contains no networking or iCloud code.
//

import Foundation
import TypeEngine

/// Keyboard-side session recorder, owned by (and confined to the serial queue
/// of) `LyklabordAutocompleteService`. Not thread-safe on its own — every
/// method must be called on the engine `queue`, exactly like `TypingSession`.
final class SessionRecorder {

    // MARK: - App Group contract (MUST match App/RecordingStore.swift)

    /// `UserDefaults` key (App Group suite) holding the id of the session the
    /// app is currently recording into. Absent/empty ⇒ disarmed.
    static let sessionIdKey = "is.solberg.lyklabord.dev.recording.sessionId"
    /// `UserDefaults` key (App Group suite) holding the unix timestamp past
    /// which this side must treat itself as disarmed (auto-expiry).
    static let armedUntilKey = "is.solberg.lyklabord.dev.recording.armedUntil"
    /// Subdirectory (under the App Group container's Documents) holding the
    /// per-session `<id>-app.jsonl` (app timeline) and `<id>-kb.jsonl` (this).
    static let sessionsSubdirectory = "sessions"

    // MARK: - Applied action (per pass)

    /// What the keyboard applied to the document in the interval leading up to
    /// a pass — forwarded from `LyklabordActionHandler`.
    enum AppliedAction {
        case autocorrect(String)
        case suggestionTap(String)
        /// The apply-time staleness guard skipped an armed autocorrect whose
        /// recorded pending token no longer matched the live proxy token
        /// (wave #28); the payload is the suggestion text that was NOT
        /// applied. Lets the analyzer count guard firings in the wild.
        case staleSkip(String)
        /// The user tapped the reserved literal-revert slot (wave 36),
        /// swapping an autocorrected word back to the byte-exact literal they
        /// typed; the payload is that literal. Distinct from an ordinary tap
        /// so the analyzer can count force-correction rejections.
        case literalRevert(String)
    }

    // MARK: - Wiring

    private static let fileQueue = DispatchQueue(label: "is.solberg.lyklabord.recording-files", qos: .utility)
    private let defaults: UserDefaults?
    /// `<container>/Documents/sessions`, or nil when no App Group container.
    private let sessionsDir: URL?

    // MARK: - Cached arm state (recomputed once per pass)

    private(set) var isArmed = false
    private var currentSessionId: String?
    private var kbLogURL: URL?
    /// Cleared for every pass, including excluded fields and disarmed capture.
    private var lastRecordedEngineMs: Double?

    // MARK: - Buffers drained on each recorded pass

    private var pendingTaps: [(char: Character, dx: Double, dy: Double)] = []
    private var pendingBackspaces = 0
    private var pendingApplied: AppliedAction?

    #if DEVELOPER_RECORDING && DEBUG
    private var dogfoodSessionId: String?
    private var dogfoodStartedAt = Date.distantPast
    private var dogfoodBytes = 0
    private var lastSurface: RecordingSurface?
    #endif

    struct RecordingSurface: Codable, Equatable {
        struct Key: Codable, Equatable {
            let label: String
            let x: Double
            let y: Double
            let width: Double
            let height: Double
        }
        let keys: [Key]
        let keyboardType: String
        let appearance: String
        let afterCursor: String?
        let selectedText: String?
    }

    private var surface: RecordingSurface?

    func updateSurface(_ surface: RecordingSurface?) {
        lastRecordedEngineMs = nil
        self.surface = surface
    }

    /// Drop samples at the field boundary, before a subsequent standard pass.
    func fieldDidChange() {
        clearBuffers()
        surface = nil
        #if DEVELOPER_RECORDING && DEBUG
        lastSurface = nil
        #endif
    }

    // MARK: - Init

    init(appGroupId: String?) {
        if let appGroupId,
            let container = FileManager.default.containerURL(
                forSecurityApplicationGroupIdentifier: appGroupId)
        {
            defaults = UserDefaults(suiteName: appGroupId)
            sessionsDir = container
                .appendingPathComponent("Documents", isDirectory: true)
                .appendingPathComponent(Self.sessionsSubdirectory, isDirectory: true)
        } else {
            defaults = nil
            sessionsDir = nil
        }
    }

    // MARK: - Capture (called between passes, on `queue`)

    /// Buffer one within-key tap sample (only kept while armed). Called from
    /// the service's existing `noteKeyTap` path — no extra keystroke cost when
    /// disarmed beyond the cached-bool check.
    func captureTap(char: Character, dx: Double, dy: Double) {
        guard isArmed else { return }
        // Cap defensively so a pathological pass can't grow unbounded.
        if pendingTaps.count < 64 { pendingTaps.append((char, dx, dy)) }
    }

    /// Buffer one backspace, forwarded from the action handler's `.backspace`
    /// release.
    func captureBackspace() {
        guard isArmed else { return }
        pendingBackspaces += 1
    }

    /// Buffer the applied action (autocorrect fired / suggestion tapped) for
    /// the next pass to attribute it to.
    func captureApplied(_ action: AppliedAction) {
        guard isArmed else { return }
        pendingApplied = action
    }

    // MARK: - Pass logging (called from performAutocomplete, on `queue`)

    /// Record one `suggestions()` pass. Refreshes the arm state (the single
    /// flag check), and — only when armed, in a standard field — appends one
    /// JSONL line to `<id>-kb.jsonl`. Buffers are always cleared so stale taps
    /// never leak across field/session boundaries.
    /// - Parameter pIcelandic: the engine's current Icelandic-lane posterior
    ///   (`TypingSession.probabilityIcelandic`, the same value `type-repl`
    ///   prints as `P(IS)`) for this pass, when the caller has a live
    ///   session. Recorded rounded to 3 decimals as `pIS`; omitted entirely
    ///   (not written as `null`) when nil — e.g. no session yet bootstrapped.
    func recordPass(
        window: String, fieldKind: FieldKind, suggestions: [Suggestion],
        pIcelandic: Double? = nil, durationMs: Double? = nil
    ) {
        lastRecordedEngineMs = nil
        refreshArmState()
        guard isArmed, fieldKind == .standard, let kbLogURL, let sid = currentSessionId else {
            clearBuffers()
            return
        }
        #if DEVELOPER_RECORDING && DEBUG
        let isDogfood = sid.hasPrefix("dogfood-")
        // A fresh main-thread standard-field snapshot is a second sensitive-field gate.
        guard !isDogfood || surface != nil else { clearBuffers(); return }
        let surfaceChanged = surface?.keys != lastSurface?.keys
            || surface?.keyboardType != lastSurface?.keyboardType
            || surface?.appearance != lastSurface?.appearance
        let recordedSurface = isDogfood && surfaceChanged ? surface : nil
        let issues = [
            pendingBackspaces >= 3 ? "backspace-burst" : nil,
            (durationMs ?? 0) >= 50 ? "slow-pass" : nil,
            { () -> String? in
                switch pendingApplied {
                case .staleSkip: return "stale-correction"
                case .literalRevert: return "correction-rejected"
                default: return nil
                }
            }(),
        ].compactMap { $0 }
        #else
        let recordedSurface: RecordingSurface? = nil
        let issues: [String] = []
        #endif
        let record = KBRecord(
            t: Date().timeIntervalSince1970,
            sid: sid,
            window: String(window.suffix(sid.hasPrefix("dogfood-") ? 160 : 40)),
            field: fieldKind.rawValue,
            bar: suggestions.map {
                KBRecord.Bar(
                    text: $0.text,
                    ac: $0.isAutocorrect,
                    vb: $0.isVerbatim,
                    rs: $0.isRestoration,
                    conf: $0.confidence)
            },
            applied: KBRecord.Applied(pendingApplied),
            taps: pendingTaps.map { KBRecord.Tap(c: String($0.char), dx: $0.dx, dy: $0.dy) },
            backspaces: pendingBackspaces,
            pIS: pIcelandic.map { (($0 * 1000).rounded()) / 1000 },
            buildID: Self.buildID, durationMs: durationMs,
            surface: recordedSurface, issues: issues,
            afterCursor: surface?.afterCursor, selectedText: surface?.selectedText)
        #if DEVELOPER_RECORDING && DEBUG
        lastSurface = surface
        #endif
        clearBuffers()
        append(record, to: kbLogURL)
        lastRecordedEngineMs = durationMs
    }

    /// Called on the engine queue after the full bridge/learning path. The
    /// observer captures scalars and a URL only; writing/encoding stays off
    /// the publication thread. Eligibility comes from the just-recorded pass.
    func deliveryObserver(serviceStartedAt: TimeInterval, preparedAt: TimeInterval,
                          dequeuedAt: TimeInterval, completedAt: TimeInterval,
                          armed: Bool) -> ((Bool, TimeInterval?) -> Void)? {
        guard let engineMs = lastRecordedEngineMs, let sessionsDir else { return nil }
        let url = sessionsDir.deletingLastPathComponent()
            .appendingPathComponent("diagnostics/autocomplete-latency.jsonl")
        let buildID = Self.buildID
        return { published, requestedAt in
            let deliveredAt = ProcessInfo.processInfo.systemUptime
            let sample = AutocompleteTimingSample(
                buildID: buildID, published: published, armed: armed,
                requestedAt: requestedAt, serviceStartedAt: serviceStartedAt,
                preparedAt: preparedAt, dequeuedAt: dequeuedAt, engineMs: engineMs,
                completedAt: completedAt, deliveredAt: deliveredAt)
            Self.fileQueue.async {
                guard var data = try? JSONEncoder().encode(sample) else { return }
                data.append(0x0a)
                let fm = FileManager.default
                try? fm.createDirectory(at: url.deletingLastPathComponent(),
                                        withIntermediateDirectories: true)
                // Independent bounded journal: timing does not enlarge raw
                // session exports, and older builds cannot grow it forever.
                if let size = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize,
                   size >= 1024 * 1024 {
                    // Keep the most recent half rather than rereading typed text.
                    if let old = try? String(contentsOf: url, encoding: .utf8) {
                        let retained = old.split(separator: "\n").suffix(512).joined(separator: "\n") + "\n"
                        try? Data(retained.utf8).write(to: url, options: .atomic)
                    }
                }
                if !fm.fileExists(atPath: url.path) { fm.createFile(atPath: url.path, contents: nil) }
                guard let handle = try? FileHandle(forWritingTo: url) else { return }
                defer { try? handle.close() }
                _ = try? handle.seekToEnd()
                try? handle.write(contentsOf: data)
            }
        }
    }

    private func clearBuffers() {
        pendingTaps.removeAll(keepingCapacity: true)
        pendingBackspaces = 0
        pendingApplied = nil
    }

    // MARK: - Arm state

    /// The one cheap check that gates everything: read the session id +
    /// expiry from the App Group suite and decide whether this side is armed.
    /// No file I/O, no allocation when disarmed.
    private func refreshArmState() {
        guard let defaults, let sessionsDir else {
            isArmed = false
            return
        }
        #if DEVELOPER_RECORDING && DEBUG
        // A separate developer opt-in; studio's foreground/expiry contract stays intact.
        if defaults.bool(forKey: "is.solberg.lyklabord.dev.dogfood.enabled"),
            defaults.double(forKey: Self.armedUntilKey) <= Date().timeIntervalSince1970 {
            let now = Date()
            if dogfoodSessionId == nil || now.timeIntervalSince(dogfoodStartedAt) >= 300
                || dogfoodBytes >= 4 * 1024 * 1024 {
                dogfoodStartedAt = now
                dogfoodSessionId = "dogfood-\(Int(now.timeIntervalSince1970))-\(UUID().uuidString)"
                dogfoodBytes = 0
                lastSurface = nil
                Self.fileQueue.async { Self.pruneDogfoodFiles(in: sessionsDir) }
            }
            isArmed = true
            currentSessionId = dogfoodSessionId
            if let dogfoodSessionId {
                kbLogURL = sessionsDir.appendingPathComponent("\(dogfoodSessionId)-kb.jsonl")
            }
            return
        }
        dogfoodSessionId = nil
        #endif
        guard let sid = defaults.string(forKey: Self.sessionIdKey), !sid.isEmpty else {
            isArmed = false
            currentSessionId = nil
            kbLogURL = nil
            return
        }
        let armedUntil = defaults.double(forKey: Self.armedUntilKey)
        guard armedUntil > Date().timeIntervalSince1970 else {
            // Auto-expired: refuse to record even though an id is still set.
            isArmed = false
            return
        }
        isArmed = true
        if sid != currentSessionId {
            currentSessionId = sid
            kbLogURL = sessionsDir.appendingPathComponent("\(sid)-kb.jsonl")
        }
    }

    static var buildID: String {
        "\(BuildInfo.engineCommit)@\(BuildInfo.buildTimestamp)"
    }

    #if DEVELOPER_RECORDING && DEBUG
    /// Rolling 100 MB budget, applied when starting each bounded segment.
    private static func pruneDogfoodFiles(in directory: URL) {
        let fm = FileManager.default
        let files = (try? fm.contentsOfDirectory(at: directory,
            includingPropertiesForKeys: [.fileSizeKey, .contentModificationDateKey])) ?? []
        let recordings = files.filter {
            $0.lastPathComponent.hasPrefix("dogfood-") && $0.lastPathComponent.hasSuffix("-kb.jsonl")
        }.sorted { $0.lastPathComponent > $1.lastPathComponent }
        var total = 0
        for file in recordings {
            total += (try? file.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
            if total > 96 * 1024 * 1024 { try? fm.removeItem(at: file) }
        }
    }
    #endif

    // MARK: - Append

    private func append(_ record: KBRecord, to url: URL) {
        guard var data = try? JSONEncoder().encode(record) else { return }
        data.append(0x0A)  // newline (JSONL)
        #if DEVELOPER_RECORDING && DEBUG
        dogfoodBytes += data.count
        #endif
        let payload = data
        let write = {
            let fm = FileManager.default
            try? fm.createDirectory(
                at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            if !fm.fileExists(atPath: url.path) {
                fm.createFile(atPath: url.path, contents: nil)
            }
            guard let handle = try? FileHandle(forWritingTo: url) else { return }
            defer { try? handle.close() }
            _ = try? handle.seekToEnd()
            try? handle.write(contentsOf: payload)
        }
        if url.lastPathComponent.hasPrefix("dogfood-") {
            Self.fileQueue.async(execute: write)
        } else {
            // Preserve the studio's existing flush-before-export behavior.
            write()
        }
    }
}

// MARK: - On-disk record (one JSON object per line)

private struct KBRecord: Encodable {
    let t: Double
    let sid: String
    let window: String
    let field: String
    let bar: [Bar]
    let applied: Applied
    let taps: [Tap]
    let backspaces: Int
    /// Engine's Icelandic-lane posterior at this pass, 3 decimals — see
    /// `SessionRecorder.recordPass(pIcelandic:)`. Omitted (not `null`) when
    /// unavailable: `analyze.py`'s `KBRecord` construction reads fields via
    /// `dict.get(...)` one at a time (no `**r` splat), so an absent OR an
    /// unrecognized extra key is silently ignored — additive by
    /// construction, verified by reading `analyze.py` (read-only, not
    /// touched by this change).
    let pIS: Double?
    let buildID: String
    let durationMs: Double?
    let surface: SessionRecorder.RecordingSurface?
    let issues: [String]
    let afterCursor: String?
    let selectedText: String?

    struct Bar: Encodable {
        let text: String
        let ac: Bool  // isAutocorrect
        let vb: Bool  // isVerbatim
        let rs: Bool  // isRestoration
        let conf: Double
    }

    struct Tap: Encodable {
        let c: String
        let dx: Double
        let dy: Double
    }

    struct Applied: Encodable {
        let kind: String  // "none" | "autocorrect" | "tap" | "stale-skip" | "literal-revert"
        let text: String?

        init(_ action: SessionRecorder.AppliedAction?) {
            switch action {
            case .autocorrect(let text): kind = "autocorrect"; self.text = text
            case .suggestionTap(let text): kind = "tap"; self.text = text
            case .staleSkip(let text): kind = "stale-skip"; self.text = text
            case .literalRevert(let text): kind = "literal-revert"; self.text = text
            case nil: kind = "none"; self.text = nil
            }
        }
    }
}

#endif
