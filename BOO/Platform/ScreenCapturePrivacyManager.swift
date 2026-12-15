import AppKit

final class ScreenCapturePrivacyManager {
    func apply(to window: NSWindow, hide: Bool) {
        // Best-effort: exclude from screen capture/sharing where supported.
        if hide {
            window.sharingType = .none
        } else {
            window.sharingType = .readOnly
        }
    }
}
