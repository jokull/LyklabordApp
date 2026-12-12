//
//  KeyboardLifecycleProbeTests.swift
//  ReplayRigUITests — present and dismiss Lyklaborð repeatedly so the
//  extension process can be inspected with `heap`/`leaks` from the Mac.
//
//  Not a pass/fail gate: it holds the host open at the end (LIFECYCLE_HOLD
//  seconds, default 120) while the extension process is still alive.
//  Requires Lyklaborð enabled in the simulator.
//

import XCTest

final class KeyboardLifecycleProbeTests: XCTestCase {

    func testPresentDismissLoop() throws {
        let app = XCUIApplication()
        app.launch()
        let field = app.textFields["replay-input"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        let loops = Int(ProcessInfo.processInfo.environment["LIFECYCLE_LOOPS"] ?? "") ?? 6
        let hold = Int(ProcessInfo.processInfo.environment["LIFECYCLE_HOLD"] ?? "") ?? 600

        func ensureLyklabord() throws {
            for _ in 0..<6 {
                for _ in 0..<20 where !period(app).exists { usleep(500_000) }
                if period(app).exists { return }
                let globe = app.buttons["Next keyboard"]
                guard globe.waitForExistence(timeout: 3) else { break }
                globe.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            }
            throw XCTSkip("Lyklaborð is not the active keyboard")
        }

        try ensureLyklabord()
        for i in 0..<loops {
            app.buttons["replay-dismiss"].tap()
            XCTAssertTrue(waitUntil { !self.period(app).exists }, "keyboard did not dismiss (\(i))")
            usleep(1_200_000)
            app.buttons["replay-focus"].tap()
            XCTAssertTrue(waitUntil { self.period(app).exists }, "keyboard did not present (\(i))")
            // Type a letter so the service runs a pass (matches the device).
            key("a", in: app).tap()
            usleep(800_000)
            NSLog("LIFECYCLE loop \(i) done")
        }
        NSLog("LIFECYCLE holding for \(hold)s")
        sleep(UInt32(hold))
    }

    private func period(_ app: XCUIApplication) -> XCUIElement { key(".", in: app) }

    private func key(_ token: String, in app: XCUIApplication) -> XCUIElement {
        let predicate = NSPredicate(format: "label ==[c] %@ OR identifier ==[c] %@", token, token)
        for query in [app.keyboards.keys, app.keyboards.buttons, app.buttons] {
            let match = query.matching(predicate).firstMatch
            if match.exists { return match }
        }
        return app.buttons[token]
    }

    private func waitUntil(timeout: TimeInterval = 10, _ condition: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if condition() { return true }
            usleep(200_000)
        }
        return condition()
    }
}
