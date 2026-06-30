import Foundation

/// Reads/writes the macOS "message shown when locked" — the same setting as
/// System Settings → Lock Screen → "Show a message when the screen is locked".
/// It appears on both the lock screen and the login window. Text only (Apple
/// provides no image/QR field here). Writing requires admin rights, so the user
/// is prompted for their password.
enum LockScreenMessage {
    private static let plist = "/Library/Preferences/com.apple.loginwindow"
    private static let key = "LoginwindowText"

    static func set(_ text: String) throws {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { try clear(); return }
        // `quoted form of` lets AppleScript handle all shell escaping for us.
        try runAdmin("do shell script \"defaults write \(plist) \(key) \" & quoted form of \(asLiteral(trimmed)) with administrator privileges")
    }

    static func clear() throws {
        // `|| true` so it doesn't fail when the key was never set.
        try runAdmin("do shell script \"defaults delete \(plist) \(key) || true\" with administrator privileges")
    }

    /// Escapes a Swift string into an AppleScript string literal.
    private static func asLiteral(_ s: String) -> String {
        let escaped = s.replacingOccurrences(of: "\\", with: "\\\\")
                       .replacingOccurrences(of: "\"", with: "\\\"")
        return "\"\(escaped)\""
    }

    private static func runAdmin(_ source: String) throws {
        guard let script = NSAppleScript(source: source) else {
            throw Failure("Could not build the script.")
        }
        var err: NSDictionary?
        script.executeAndReturnError(&err)
        if let err, let msg = err[NSAppleScript.errorMessage] as? String {
            throw Failure(msg)
        }
    }

    struct Failure: LocalizedError {
        let message: String
        init(_ m: String) { message = m }
        var errorDescription: String? { message }
    }
}
