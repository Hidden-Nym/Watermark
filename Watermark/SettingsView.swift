import SwiftUI
import ServiceManagement

struct SettingsView: View {
    @ObservedObject var settings: WatermarkSettings
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var lockAlert: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Toggle("Show watermark", isOn: $settings.enabled)
                .font(.headline)

            Divider()

            VStack(alignment: .leading, spacing: 6) {
                Text("Text").font(.subheadline).foregroundStyle(.secondary)
                TextField("Primary line", text: $settings.primaryText)
                TextField("Secondary line (optional)", text: $settings.secondaryText)
            }

            Divider()

            VStack(alignment: .leading, spacing: 6) {
                Picker("Position", selection: $settings.position) {
                    ForEach(WatermarkPosition.allCases) { pos in
                        Text(pos.label).tag(pos)
                    }
                }

                if settings.position == .custom {
                    HStack {
                        Text("X").frame(width: 14, alignment: .leading)
                        TextField("X", value: $settings.customX, format: .number)
                            .frame(width: 64)
                        Text("Y").frame(width: 14, alignment: .leading)
                        TextField("Y", value: $settings.customY, format: .number)
                            .frame(width: 64)
                        Text("pts from top-left").foregroundStyle(.secondary).font(.caption)
                    }
                } else {
                    slider("Margin", value: $settings.margin, in: 0...200, unit: "pt")
                }
            }

            Divider()

            slider("Size", value: $settings.fontSize, in: 8...120, unit: "pt")
            slider("Opacity", value: $settings.opacity, in: 0.05...1.0, percent: true)

            Divider()

            VStack(alignment: .leading, spacing: 6) {
                Toggle("Show QR / barcode", isOn: $settings.showCode)
                if settings.showCode {
                    Picker("Type", selection: $settings.codeKind) {
                        ForEach(CodeKind.allCases) { kind in
                            Text(kind.label).tag(kind)
                        }
                    }
                    TextField("Content (URL or text)", text: $settings.codeContent)
                    slider("Code size", value: $settings.codeSize, in: 48...300, unit: "pt")
                    Text("Tip: keep opacity high so the code stays scannable.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }

            Divider()

            VStack(alignment: .leading, spacing: 6) {
                Text("Lock screen message").font(.subheadline).foregroundStyle(.secondary)
                TextField("Shown on the lock & login screen", text: $settings.lockMessage)
                HStack {
                    Button("Apply") { applyLockMessage(settings.lockMessage) }
                    Button("Clear") { applyLockMessage("") }
                    Spacer()
                }
                Text("Text only — applies system-wide and asks for your password.")
                    .font(.caption).foregroundStyle(.secondary)
            }

            Divider()

            Toggle("Launch at login", isOn: $launchAtLogin)
                .onChange(of: launchAtLogin) { _, on in setLaunchAtLogin(on) }

            HStack {
                Spacer()
                Button("Quit") { NSApplication.shared.terminate(nil) }
            }
        }
        .padding(16)
        .frame(width: 320)
        .alert("Lock screen", isPresented: Binding(
            get: { lockAlert != nil },
            set: { if !$0 { lockAlert = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(lockAlert ?? "")
        }
    }

    private func applyLockMessage(_ text: String) {
        do {
            if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                try LockScreenMessage.clear()
                lockAlert = "Lock screen message cleared."
            } else {
                try LockScreenMessage.set(text)
                lockAlert = "Lock screen message updated."
            }
        } catch {
            lockAlert = "Couldn't update: \(error.localizedDescription)"
        }
    }

    @ViewBuilder
    private func slider(_ title: String, value: Binding<Double>,
                        in range: ClosedRange<Double>,
                        unit: String = "", percent: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(title).font(.subheadline).foregroundStyle(.secondary)
                Spacer()
                Text(percent ? "\(Int(value.wrappedValue * 100))%"
                             : "\(Int(value.wrappedValue)) \(unit)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Slider(value: value, in: range)
        }
    }

    private func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled { try SMAppService.mainApp.register() }
            else       { try SMAppService.mainApp.unregister() }
        } catch {
            // Revert the toggle if the system rejected the change.
            launchAtLogin = SMAppService.mainApp.status == .enabled
            NSLog("Launch-at-login change failed: \(error)")
        }
    }
}
