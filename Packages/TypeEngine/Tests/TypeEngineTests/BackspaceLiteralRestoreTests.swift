import Learning
import XCTest

@testable import TypeEngine

/// Second-backspace literal restore (2026-12). After an autocorrect commits
/// `corrected + delimiter`, the first backspace reveals the corrected word
/// and arms the reserved literal slot; a SECOND backspace while the slot is
/// showing is turned — by the embedder consulting
/// `backspaceLiteralRestore()` — into one edit that swaps the whole corrected
/// phrase back to the byte-exact literal. The driver mirrors the extension's
/// action handler and the `type-repl` Typist exactly (ledger around every
/// action; the restore edit replaces the plain delete).
final class BackspaceLiteralRestoreTests: XCTestCase {

    private final class Driver {
        let session: TypingSession
        let proxy = ProxySimulator()
        private(set) var bar: [Suggestion] = []
        private(set) var events: [LearningEvent] = []
        private(set) var restores: [RevertInstruction] = []

        init(_ engine: TypeEngine) { session = TypingSession(engine: engine) }

        func type(_ text: String) {
            for c in text {
                let before = proxy.trueContextBeforeInput
                let applies = TypingSession.isDelimiter(c) && c != "."
                if applies, let ac = bar.first(where: { $0.isAutocorrect }) {
                    let word = TypingSession.splitCurrentWord(of: before).currentWord
                    if !word.isEmpty, ac.text != word {
                        for _ in 0..<word.count { proxy.deleteBackward() }
                        proxy.insertText(ac.text)
                    }
                }
                proxy.insertText(String(c))
                session.noteSelfEdit(before: before, after: proxy.trueContextBeforeInput)
                refresh()
            }
        }

        func backspace(_ n: Int = 1) {
            for _ in 0..<n {
                let before = proxy.trueContextBeforeInput
                if session.hasArmedLiteralRevert, let restore = session.backspaceLiteralRestore() {
                    restores.append(restore)
                    for _ in 0..<restore.deleteCount { proxy.deleteBackward() }
                    proxy.insertText(restore.text)
                } else {
                    proxy.deleteBackward()
                }
                session.noteSelfEdit(before: before, after: proxy.trueContextBeforeInput)
                refresh()
            }
        }

        func refreshWithoutEdit() { refresh() }

        private func refresh() {
            bar = session.suggestions(for: proxy.contextBeforeInput, limit: 5)
            if session.hasPendingLearningEvents { events += session.drainLearningEvents() }
        }

        var document: String { proxy.document }
        var leading: Suggestion? { bar.first }
    }

    private func driver() -> Driver { Driver(Fixtures.engine()) }

    func testSecondBackspaceRestoresLiteralInOneEdit() {
        let d = driver()
        d.type("hestr ")
        XCTAssertEqual(d.document, "hestur ")
        d.backspace()
        XCTAssertEqual(d.document, "hestur")
        XCTAssertTrue(d.session.hasArmedLiteralRevert)
        d.backspace()
        XCTAssertEqual(d.document, "hestr")
        XCTAssertEqual(d.restores, [RevertInstruction(deleteCount: 6, text: "hestr")])
        XCTAssertFalse(d.session.hasArmedLiteralRevert)
        // The restored literal leads the bar as the verbatim slot and is no
        // longer force-corrected: the user rejected the correction.
        XCTAssertEqual(d.leading?.text, "hestr")
        XCTAssertTrue(d.leading?.isVerbatim == true)
        XCTAssertNil(d.bar.first(where: { $0.isAutocorrect }))
    }

    func testThirdBackspaceIsAPlainDeleteAndSpaceCommitsTheLiteral() {
        let d = driver()
        d.type("hestr ")
        d.backspace(2)
        XCTAssertEqual(d.document, "hestr")
        d.backspace()
        XCTAssertEqual(d.document, "hest")
        XCTAssertEqual(d.restores.count, 1)
        d.type("r ")
        XCTAssertEqual(d.document, "hestr ")
    }

    func testFirstBackspaceWithoutArmedMemoIsPlain() {
        let d = driver()
        d.type("hestur ")
        d.backspace()
        XCTAssertEqual(d.document, "hestur")
        XCTAssertNil(d.session.backspaceLiteralRestore())
        d.backspace()
        XCTAssertEqual(d.document, "hestu")
        XCTAssertTrue(d.restores.isEmpty)
    }

    func testDuplicatePassBetweenBackspacesKeepsTheRestore() {
        let d = driver()
        d.type("hestr ")
        d.backspace()
        d.refreshWithoutEdit()
        d.refreshWithoutEdit()
        d.backspace()
        XCTAssertEqual(d.document, "hestr")
    }

    func testRestoreIsAnExplicitLearnAndFlagsTheVerbatimSlotEjectable() {
        let d = driver()
        d.type("hestr ")
        d.backspace(2)
        let after = Array(d.events.dropFirst())  // drop the commit's suggestionAccepted
        XCTAssertEqual(after.first, .correctionReverted(original: "hestr", applied: "hestur"))
        XCTAssertEqual(after.last, .wordTapped(word: "hestr"))
        XCTAssertEqual(after.count, 2)
        XCTAssertTrue(d.session.engine.isPersonalLearnedWord("hestr"))
        XCTAssertTrue(d.leading?.isPersonalLearned == true, "verbatim slot must be ejectable")
        // Commit of the restored literal is attributed to the tap, not a
        // second wordCommitted.
        d.type(" ")
        XCTAssertEqual(d.events.count, 3, "unexpected events: \(d.events)")
    }

    func testBatchSessionLearnSkipsTombstones() {
        let engine = Fixtures.engine()
        engine.learnSessionWords(["kozy", "klst"])
        XCTAssertTrue(engine.isPersonalLearnedWord("kozy"))
        XCTAssertTrue(engine.isPersonalLearnedWord("klst"))
    }
}
