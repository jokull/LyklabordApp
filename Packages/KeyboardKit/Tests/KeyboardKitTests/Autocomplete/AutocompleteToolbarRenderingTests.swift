#if os(iOS)
import KeyboardKit
import SwiftUI
import UIKit
import XCTest

final class AutocompleteToolbarRenderingTests: XCTestCase {
    /// Exercise the actual toolbar at the extension's 44pt height. Each long
    /// word independently switches from Text to ScrollView; slot reuse must
    /// not re-enable system blur when suggestions change while typing.
    @MainActor
    func testOverflowLabelsDoNotAddSystemEdgeBlur() async throws {
        guard #available(iOS 26.0, *) else { throw XCTSkip("Scroll edge effects require iOS 26") }
        let host = UIHostingController(rootView: AnyView(EmptyView()))
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 200))
        window.rootViewController = host
        window.makeKeyAndVisible()
        defer { window.isHidden = true }

        let cases: [(words: [String], scrollingSlots: Int)] = [
            (["cat", "dog", "hello"], 0),
            (["cat", "sjúkratryggingar", "heilbrigðisráðuneytið"], 2),
            (["sjúkratryggingar", "heilbrigðisráðuneytið", "sjúkratryggingarnar"], 3),
            (["cat", "dog", "hello"], 0)
        ]
        for (words, expectedCount) in cases {
            host.rootView = AnyView(
                Autocomplete.Toolbar(
                    suggestions: words.map { .init(text: $0, type: .regular) },
                    suggestionAction: { _ in }
                )
                .autocompleteToolbarStyle(.init(height: 44, padding: 2))
                .frame(width: 390, height: 44)
            )
            host.view.layoutIfNeeded()
            try await Task.sleep(nanoseconds: 100_000_000)
            host.view.layoutIfNeeded()
            let scrolls = scrollViews(in: host.view)
            XCTAssertEqual(scrolls.count, expectedCount)
            for scroll in scrolls {
                XCTAssertGreaterThan(scroll.contentSize.width, scroll.bounds.width)
                XCTAssertTrue(scroll.isScrollEnabled, "Long words remain horizontally accessible")
                XCTAssertTrue(scroll.topEdgeEffect.isHidden)
                XCTAssertTrue(scroll.bottomEdgeEffect.isHidden)
                XCTAssertTrue(scroll.leftEdgeEffect.isHidden)
                XCTAssertTrue(scroll.rightEdgeEffect.isHidden)
            }
        }
    }

    @MainActor
    private func scrollViews(in view: UIView) -> [UIScrollView] {
        (view as? UIScrollView).map { [$0] } ?? view.subviews.flatMap { scrollViews(in: $0) }
    }
}
#endif
