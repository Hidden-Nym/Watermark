import AppKit
import SwiftUI
import Combine

/// The SwiftUI content drawn inside the desktop window.
private struct WatermarkLabel: View {
    @ObservedObject var settings: WatermarkSettings

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                if !settings.primaryText.isEmpty {
                    Text(settings.primaryText)
                        .font(.system(size: settings.fontSize, weight: .regular))
                }
                if !settings.secondaryText.isEmpty {
                    Text(settings.secondaryText)
                        .font(.system(size: max(8, settings.fontSize * 0.5), weight: .regular))
                }
            }
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.35), radius: 1, x: 0, y: 1)

            if settings.showCode,
               let code = CodeImage.make(settings.codeContent,
                                         kind: settings.codeKind,
                                         pointSize: settings.codeSize) {
                Image(nsImage: code)
                    .interpolation(.none)               // keep modules crisp
                    .resizable()
                    .frame(width: codeWidth(code), height: settings.codeSize)
                    .padding(6)
                    .background(.white, in: RoundedRectangle(cornerRadius: 6))
            }
        }
        .opacity(settings.opacity)
        .fixedSize()
        .padding(4)
    }

    /// Barcodes are wide and short; QR codes are square. Preserve aspect ratio.
    private func codeWidth(_ image: NSImage) -> CGFloat {
        guard image.size.height > 0 else { return settings.codeSize }
        return settings.codeSize * (image.size.width / image.size.height)
    }
}

/// Owns a borderless, click-through window pinned to the desktop layer
/// (above the wallpaper, behind all app windows) that shows the watermark.
final class OverlayController {
    private let settings: WatermarkSettings
    private var window: NSPanel!
    private var cancellables = Set<AnyCancellable>()

    init(settings: WatermarkSettings) {
        self.settings = settings
        buildWindow()
        refresh()

        // objectWillChange fires *before* the value updates, so hop to the next
        // runloop tick where @Published values are already current.
        settings.objectWillChange
            .receive(on: RunLoop.main)
            .sink { [weak self] in self?.refresh() }
            .store(in: &cancellables)

        // Reposition when displays change (resolution, arrangement, plug/unplug).
        NotificationCenter.default
            .publisher(for: NSApplication.didChangeScreenParametersNotification)
            .sink { [weak self] _ in self?.refresh() }
            .store(in: &cancellables)
    }

    private func buildWindow() {
        let panel = NSPanel(
            contentRect: .zero,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true          // click-through
        panel.isReleasedWhenClosed = false
        // Sit on the desktop-icon layer: above the wallpaper, below every app window.
        panel.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)))
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        window = panel
    }

    private func refresh() {
        guard let screen = NSScreen.main else { return }

        let hosting = NSHostingView(rootView: WatermarkLabel(settings: settings))
        window.contentView = hosting
        hosting.layoutSubtreeIfNeeded()
        let size = hosting.fittingSize

        window.setContentSize(size)
        window.setFrameOrigin(origin(for: size, on: screen))

        if settings.enabled {
            // A background (accessory) app isn't "active", so orderFront(nil)
            // may not display the window. orderFrontRegardless() always does.
            window.orderFrontRegardless()
        } else {
            window.orderOut(nil)
        }
    }

    /// AppKit screen coordinates have their origin at the BOTTOM-left.
    private func origin(for size: NSSize, on screen: NSScreen) -> NSPoint {
        let f = screen.frame
        let m = settings.margin

        switch settings.position {
        case .bottomRight:
            return NSPoint(x: f.maxX - size.width - m, y: f.minY + m)
        case .bottomLeft:
            return NSPoint(x: f.minX + m, y: f.minY + m)
        case .topRight:
            return NSPoint(x: f.maxX - size.width - m, y: f.maxY - size.height - m)
        case .topLeft:
            return NSPoint(x: f.minX + m, y: f.maxY - size.height - m)
        case .center:
            return NSPoint(x: f.midX - size.width / 2, y: f.midY - size.height / 2)
        case .custom:
            // customX/Y are measured from the top-left; flip Y into AppKit space.
            return NSPoint(x: f.minX + settings.customX,
                           y: f.maxY - settings.customY - size.height)
        }
    }
}
