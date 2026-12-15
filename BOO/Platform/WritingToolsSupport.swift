import AppKit
import SwiftUI

@MainActor
enum WritingToolsSupport {
    /// Turns off Apple Intelligence / “Write with Siri” on AppKit text controls.
    static func disable(on field: NSTextField) {
        // writingToolsBehavior lives on NSTextView / field editor, not always on NSTextField.
        if let editor = field.currentEditor() as? NSTextView {
            disable(on: editor)
        }
    }

    static func disable(on textView: NSTextView) {
        if #available(macOS 15.1, *) {
            textView.writingToolsBehavior = .none
        }
        textView.isAutomaticTextCompletionEnabled = false
        textView.isAutomaticSpellingCorrectionEnabled = false
        textView.isContinuousSpellCheckingEnabled = false
        textView.isGrammarCheckingEnabled = false
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.isAutomaticDataDetectionEnabled = false
        textView.isAutomaticLinkDetectionEnabled = false
        textView.isAutomaticTextReplacementEnabled = false
    }
}

extension View {
    /// SwiftUI-side disable for Writing Tools / Write with Siri where supported.
    @ViewBuilder
    func booDisableWritingTools() -> some View {
        if #available(macOS 15.1, *) {
            self.writingToolsBehavior(.disabled)
        } else {
            self
        }
    }
}
