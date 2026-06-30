import Foundation
import Combine

/// Where the watermark sits on screen.
enum WatermarkPosition: String, CaseIterable, Identifiable {
    case bottomRight, bottomLeft, topRight, topLeft, center, custom

    var id: String { rawValue }

    var label: String {
        switch self {
        case .bottomRight: return "Bottom Right"
        case .bottomLeft:  return "Bottom Left"
        case .topRight:    return "Top Right"
        case .topLeft:     return "Top Left"
        case .center:      return "Center"
        case .custom:      return "Custom (X / Y)"
        }
    }
}

/// Shared, persisted configuration for the watermark.
/// Changes publish through `objectWillChange`; `OverlayController` listens and redraws.
final class WatermarkSettings: ObservableObject {
    static let shared = WatermarkSettings()

    private let d = UserDefaults.standard

    @Published var enabled: Bool            { didSet { d.set(enabled, forKey: "enabled") } }
    @Published var primaryText: String      { didSet { d.set(primaryText, forKey: "primaryText") } }
    @Published var secondaryText: String    { didSet { d.set(secondaryText, forKey: "secondaryText") } }
    @Published var fontSize: Double          { didSet { d.set(fontSize, forKey: "fontSize") } }
    @Published var opacity: Double           { didSet { d.set(opacity, forKey: "opacity") } }
    @Published var margin: Double            { didSet { d.set(margin, forKey: "margin") } }
    @Published var position: WatermarkPosition {
        didSet { d.set(position.rawValue, forKey: "position") }
    }
    /// Custom offset in points, measured from the TOP-LEFT of the main screen (Windows-style mental model).
    @Published var customX: Double           { didSet { d.set(customX, forKey: "customX") } }
    @Published var customY: Double           { didSet { d.set(customY, forKey: "customY") } }

    // Optional QR / barcode shown alongside the text.
    @Published var showCode: Bool            { didSet { d.set(showCode, forKey: "showCode") } }
    @Published var codeContent: String       { didSet { d.set(codeContent, forKey: "codeContent") } }
    @Published var codeSize: Double          { didSet { d.set(codeSize, forKey: "codeSize") } }
    @Published var codeKind: CodeKind {
        didSet { d.set(codeKind.rawValue, forKey: "codeKind") }
    }

    /// Text for the macOS lock screen / login window (applied on demand, needs admin).
    @Published var lockMessage: String       { didSet { d.set(lockMessage, forKey: "lockMessage") } }

    private init() {
        // Register sensible defaults the first time the app runs.
        d.register(defaults: [
            "enabled": true,
            "primaryText": "Activate macOS",
            "secondaryText": "Go to Settings to activate macOS.",
            "fontSize": 28.0,
            "opacity": 0.45,
            "margin": 24.0,
            "position": WatermarkPosition.bottomRight.rawValue,
            "customX": 100.0,
            "customY": 100.0,
            "showCode": false,
            "codeContent": "https://example.com",
            "codeSize": 96.0,
            "codeKind": CodeKind.qr.rawValue,
            "lockMessage": "",
        ])

        enabled       = d.bool(forKey: "enabled")
        primaryText   = d.string(forKey: "primaryText") ?? "Activate macOS"
        secondaryText = d.string(forKey: "secondaryText") ?? ""
        fontSize      = d.double(forKey: "fontSize")
        opacity       = d.double(forKey: "opacity")
        margin        = d.double(forKey: "margin")
        position      = WatermarkPosition(rawValue: d.string(forKey: "position") ?? "") ?? .bottomRight
        customX       = d.double(forKey: "customX")
        customY       = d.double(forKey: "customY")
        showCode      = d.bool(forKey: "showCode")
        codeContent   = d.string(forKey: "codeContent") ?? "https://example.com"
        codeSize      = d.double(forKey: "codeSize")
        codeKind      = CodeKind(rawValue: d.string(forKey: "codeKind") ?? "") ?? .qr
        lockMessage   = d.string(forKey: "lockMessage") ?? ""
    }
}
