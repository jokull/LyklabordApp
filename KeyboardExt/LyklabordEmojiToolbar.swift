//
//  LyklabordEmojiToolbar.swift
//  LyklabordKeyboard
//
//  The autocomplete toolbar with one Lyklaborð twist: when there are no
//  suggestions to show (idle, or an empty field), the bar — which would
//  otherwise sit blank — is repurposed into a quick strip of the user's
//  most-used emoji (frecency, see EmojiFrequencyStore). The moment real
//  autocomplete suggestions exist, the standard toolbar returns.
//
//  Taps route through the shared action handler, so inserting an emoji here
//  also records it back into the frecency store (self-reinforcing) and reuses
//  the same feedback/insert path as every other key. On-device only.
//

import SwiftUI
import KeyboardKit

/// The autocomplete toolbar with two Lyklaborð twists:
///
/// - **Empty state** → a frecency emoji strip instead of a blank bar.
/// - **Hoisted slot** → when an autocorrect is armed, that word already lives
///   on the (blue) spacebar — see DevSpaceContent — so the bar drops it and
///   backfills with the next candidate (the service publishes 4 for this).
///   Net effect: the bar always shows up to three *distinct* suggestions —
///   verbatim escape hatch + two more — instead of duplicating the spacebar.
///   Filtering happens HERE only; `autocompleteContext.suggestions` keeps the
///   armed suggestion, which is what the space-commit path reads.
///   PERSONAL-LEARNED armed words are exempt from hoisting entirely
///   (`armedAutocorrectText` excludes them): the spacebar has no long-press,
///   so hoisting would remove the eject affordance — they stay in the bar as
///   a highlighted chip and `armed` is false here, taking the prefix(3) path.
/// - **Emoji slot** → a strong label match arrives as `.emoji`; KeyboardKit's
///   toolbar drops one plain candidate and renders that emoji in its place.
///   The bar therefore stays at three slots, and emoji never affect the armed
///   autocorrect/spacebar path.
struct LyklabordToolbar<Standard: View>: View {

    @ObservedObject var autocompleteContext: AutocompleteContext
    let actionHandler: KeyboardActionHandler
    let suggestionAction: (Autocomplete.Suggestion) -> Void
    let standard: Standard
    /// Frecency emoji for the empty state, snapshotted ONCE per keyboard
    /// presentation by the controller (`viewWillAppear`). Not read from the
    /// store here: this body re-evaluates on every autocomplete publish, and
    /// tapping an emoji records a use, so a live `top(8)` re-sorted the row
    /// under the user's finger (bug report 2026-09-16).
    let frecencyEmojis: [String]
    /// Text before the cursor at render time (main thread, read from the
    /// proxy by the controller). The body re-evaluates on every autocomplete
    /// publish, which follows each insertion, so the read is current.
    var textBeforeCursor: () -> String = { "" }

    var body: some View {
        let all = autocompleteContext.suggestions
        // The frecency row stays up while the field is empty OR holds only
        // emoji (plus whitespace): a user starting a message with three
        // hearts taps the same row three times instead of losing it to the
        // prediction bar after the first heart (feedback 2026-12-12). The
        // first letter or punctuation hands the bar back to the engine.
        if all.isEmpty || Self.isEmojiOnly(textBeforeCursor()) {
            EmojiFrecencyRow(emojis: frecencyEmojis, actionHandler: actionHandler)
        } else {
            let plain = all.filter { $0.type != .emoji }
            let emoji = all.filter { $0.type == .emoji }
            let armed = autocompleteContext.armedAutocorrectText != nil
            let bar = armed
                ? plain.filter { !$0.isAutocorrect }
                : Array(plain.prefix(3))
            Autocomplete.Toolbar(
                suggestions: Array(bar.prefix(3)) + emoji,
                suggestionAction: suggestionAction
            )
        }
    }
}

extension LyklabordToolbar {
    /// True when `text` is non-empty after trimming whitespace and every
    /// remaining grapheme is an emoji (presentation emoji, modifier
    /// sequences, keycaps and flags included; bare digits and `#` excluded).
    static func isEmojiOnly(_ text: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        return trimmed.allSatisfy { character in
            let scalars = character.unicodeScalars
            guard let first = scalars.first else { return false }
            if scalars.contains(where: {
                $0.properties.isEmojiPresentation || $0.properties.isEmojiModifier
                    || $0 == "\u{FE0F}" || $0 == "\u{200D}"
            }) { return true }
            return first.properties.isEmoji && !first.isASCII
        }
    }
}

/// A single row of the top frecency emoji, spread evenly across the toolbar
/// width. The ORDER is owned by the caller and fixed for the whole keyboard
/// presentation (see `LyklabordToolbar.frecencyEmojis`): SwiftUI re-creates
/// this struct on every toolbar re-render, so a stored-property `top(8)`
/// here re-sorted the row after each tap.
private struct EmojiFrecencyRow: View {

    let emojis: [String]
    let actionHandler: KeyboardActionHandler

    var body: some View {
        HStack(spacing: 0) {
            ForEach(emojis, id: \.self) { emoji in
                Button {
                    actionHandler.handle(.release, on: .emoji(KeyboardKit.Emoji(emoji)))
                } label: {
                    Text(emoji)
                        .font(.system(size: 22))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .frame(height: LyklabordKeyboardMetrics.toolbarHeight)
    }
}
