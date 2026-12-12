import XCTest

@testable import TypeEngine

/// Action-policy gates from the 2026-12 dogfood wave: the split half-word
/// discipline and the capitalized mid-sentence proper-noun rule. Tiny
/// deterministic lexicons — the device cases ("Nevermind" → "Never ind",
/// "boarda Haneda" → "Handa") arose from time-budget-truncated generation
/// and a lone-candidate pool, neither of which the headless lab reproduces
/// byte-for-byte, so the gates are pinned directly here.
final class DogfoodPolicyTests: XCTestCase {

    private func corrector(_ config: EngineConfig = EngineConfig()) -> Corrector {
        Corrector(
            icelandic: DictLexicon(unigrams: ["og": 100_000, "að": 90_000, "hestur": 5_000]),
            english: DictLexicon(unigrams: [
                "the": 200_000, "and": 180_000, "it": 150_000, "never": 60_000,
                "mind": 40_000, "what": 90_000, "ind": 40, "sup": 30,
            ]),
            config: config
        )
    }

    private func autocorrect(_ result: CorrectionResult) -> String? {
        result.suggestions.first(where: \.isAutocorrect)?.text
    }

    // MARK: - Split half discipline

    func testJunkShortHalfKeepsTheSplitBarOnly() {
        var config = EngineConfig()
        // Isolate the half gate: let the margin and single-repair gates pass.
        config.splitAutocorrectMargin = 0
        let gated = corrector(config).correct(typed: "whatind", pIcelandic: 0.5)
        XCTAssertTrue(
            gated.suggestions.contains { $0.text == "what ind" },
            "the split must still be OFFERED, got \(gated.suggestions.map(\.text))")
        XCTAssertNil(autocorrect(gated), "a junk residue half must never auto-apply")

        var ungated = config
        ungated.splitHalfShortMinZ = -.infinity
        XCTAssertEqual(
            autocorrect(corrector(ungated).correct(typed: "whatind", pIcelandic: 0.5)),
            "what ind",
            "with the half floor disabled the same split fires — the gate alone decides")
    }

    func testHonestShortHalvesStillSplit() {
        var config = EngineConfig()
        config.splitAutocorrectMargin = 0
        let result = corrector(config).correct(typed: "whatthe", pIcelandic: 0.5)
        XCTAssertEqual(autocorrect(result), "what the")
    }

    func testJunkSplitWinnerStaysBarOnlyWhileTheHonestSplitIsRunnerUp() {
        // The device shape: "Never ind" (m spent as the space) outranks the
        // honest "Never mind" on channel cost. The gate holds the junk
        // winner bar-only; the honest split stays offered for a tap.
        var config = EngineConfig()
        config.splitAutocorrectMargin = 0
        let result = corrector(config).correct(typed: "nevermind", pIcelandic: 0.5)
        XCTAssertEqual(result.suggestions.first?.text, "never ind")
        XCTAssertTrue(result.suggestions.contains { $0.text == "never mind" })
        XCTAssertNil(autocorrect(result))
    }

    // MARK: - Capitalized mid-sentence proper-noun rule

    func testCapitalizedMidSentenceTokenDoublesTheRequiredMargin() {
        let initial = CorrectionTrace()
        _ = corrector().correct(typed: "Hestud", pIcelandic: 0.9, trace: initial)
        let mid = CorrectionTrace()
        _ = corrector().correct(
            typed: "Hestud", previousWord: "og", pIcelandic: 0.9,
            capitalizedMidSentence: true, trace: mid)
        XCTAssertEqual(initial.rule, "ordinary-unknown")
        XCTAssertEqual(mid.rule, "ordinary-unknown")
        XCTAssertEqual(
            mid.requiredMargin, (initial.requiredMargin ?? 0) * 2,
            "a capital past a sentence start doubles the margin bar")
        XCTAssertTrue(mid.gates.contains { $0.name == "capitalizedMidSentence" })
        XCTAssertFalse(initial.gates.contains { $0.name == "capitalizedMidSentence" })

        var off = EngineConfig()
        off.capitalizedMidSentenceMarginScale = 1
        let relaxed = CorrectionTrace()
        _ = corrector(off).correct(
            typed: "Hestud", previousWord: "og", pIcelandic: 0.9,
            capitalizedMidSentence: true, trace: relaxed)
        XCTAssertEqual(relaxed.requiredMargin, initial.requiredMargin, "the knob alone decides")
    }

    func testLoneCapitalizedWinnerBarIsOffByDefaultButHoldsWhenSet() {
        // Dev A/B 2026-12-12: a lone-candidate veto cost 181 honest fires,
        // so the bar ships disabled; the knob still works when raised.
        XCTAssertEqual(autocorrect(corrector().correct(
            typed: "Hestud", previousWord: "og", pIcelandic: 0.9,
            capitalizedMidSentence: true))?.lowercased(), "hestur")
        var strict = EngineConfig()
        strict.capitalizedMidSentenceLoneWinnerMinZ = .infinity
        XCTAssertNil(autocorrect(corrector(strict).correct(
            typed: "Hestud", previousWord: "og", pIcelandic: 0.9,
            capitalizedMidSentence: true)))
    }
}
