//
//  AutocompleteContextTests.swift
//  KeyboardKit
//
//  Created by Daniel Saidi on 2024-08-26.
//  Copyright © 2024-2025 Daniel Saidi. All rights reserved.
//

import KeyboardKit
import XCTest

final class AutocompleteContextTests: XCTestCase {

    let context = AutocompleteContext()

    func testDeliveryObserverRunsAfterMainQueuePublication() async {
        let delivered = expectation(description: "published")
        let result = Autocomplete.ServiceResult(
            inputText: "teh", suggestions: [.init(text: "the", type: .autocorrect)],
            onDelivery: { published, requestedAt in
                XCTAssertTrue(Thread.isMainThread)
                XCTAssertTrue(published)
                XCTAssertEqual(requestedAt, 42)
                XCTAssertEqual(self.context.suggestionsFromService.first?.text, "the")
                delivered.fulfill()
            })
        context.update(with: result, requestedAt: 42)
        await fulfillment(of: [delivered], timeout: 2)
    }

    func testOutdatedResultReportsDiscardWithoutPublishing() {
        context.suggestionsFromService = [.init(text: "current", type: .regular)]
        var deliveries = 0
        context.update(with: .init(
            inputText: "old", suggestions: [.init(text: "old", type: .autocorrect)],
            isOutdated: true, onDelivery: { published, requestedAt in
                XCTAssertFalse(published)
                XCTAssertNil(requestedAt)
                deliveries += 1
            }))
        XCTAssertEqual(deliveries, 1)
        XCTAssertEqual(context.suggestionsFromService.first?.text, "current")
    }
    
    func testCanBeUpdatedWithAutocompleteServiceResult() async {
        context.isLoading = true
        let result = Autocomplete.ServiceResult(
            inputText: "foo",
            suggestions: .preview,
            emojiSuggestions: [.init(text: "😊", type: .emoji)],
            nextCharacterPredictions: ["a": 0.5]
        )
        context.update(with: result)
        
        await MainActor.run {
            XCTAssertEqual(context.isLoading, false)
            XCTAssertNil(context.lastError)
            XCTAssertEqual(context.suggestionsFromService, result.suggestions)
            XCTAssertEqual(context.emojiSuggestions, result.emojiSuggestions)
            XCTAssertEqual(context.suggestions, result.suggestions + (result.emojiSuggestions ?? []))
            XCTAssertEqual(context.nextCharacterPredictions, ["a": 0.5])
        }
    }
    
    func testCanGetNextCharacterProbabilityForStringsAndActions() {
        context.nextCharacterPredictions = [
            "a": 0.1,
            "b": 0.2
        ]

        XCTAssertEqual(context.nextCharacterPrediction(for: "a"), 0.1)
        XCTAssertEqual(context.nextCharacterPrediction(for: "b"), 0.2)
        XCTAssertEqual(context.nextCharacterPrediction(for: "c"), 0.0)
        XCTAssertEqual(context.nextCharacterPrediction(for: .character("a")), 0.1)
        XCTAssertEqual(context.nextCharacterPrediction(for: .backspace), 0)
    }
}
