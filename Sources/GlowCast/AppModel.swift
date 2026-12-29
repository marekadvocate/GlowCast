import SwiftUI
import GlowCastCore

@MainActor
final class AppModel: ObservableObject {
    @Published var settings: AppSettings {
        didSet {
            store.save(settings)
        }
    }
    @Published var statusText: String = "Searching for a QuadCast mic…"
    @Published var colorZone: ColorZone = .both
    @Published var needsPermission = false
    @Published var deviceConnected = false

    private let store: SettingsStore
    private let hid = HIDDevice()
    private let quadCastS = QuadCastSDevice()
    private lazy var engine = DriverEngine(hid: hid, quadCastS: quadCastS)

    init(store: SettingsStore = .standard) {
        self.store = store
        self.settings = store.load()

        hid.onStateChange = { [weak self] _ in self?.deviceChanged() }
        quadCastS.onStateChange = { [weak self] _ in self?.deviceChanged() }
        engine.settingsProvider = { [weak self] in self?.settings ?? .default }

        hid.start()
        engine.start()
    }

    /// Shows whichever mic is connected; otherwise the first problem worth reporting.
    private func deviceChanged() {
        engine.reschedule()
        if hid.state == .connected {
            apply(.connected, name: "QuadCast 2 S")
        } else if quadCastS.state == .connected {
            apply(.connected, name: "QuadCast S")
        } else {
            apply(hid.state != .disconnected ? hid.state : quadCastS.state, name: "")
        }
    }

    private func apply(_ state: HIDDevice.State, name: String) {
        switch state {
        case .connected:
            statusText = "\(name) connected"
            needsPermission = false
            deviceConnected = true
        case .disconnected:
            statusText = "Mic not connected"
            needsPermission = false
            deviceConnected = false
        case .notPermitted:
            statusText = "Input Monitoring permission needed"
            needsPermission = true
            deviceConnected = false
        case .error(let m):
            statusText = "Error: \(m)"
            needsPermission = false
            deviceConnected = false
        }
    }

    func setLaunchAtLogin(_ on: Bool) {
        settings.launchAtLogin = on
        LoginItemManager.setEnabled(on)
    }

    /// Applies a color to the selected zone and shows it as a solid color.
    func pickColor(_ hex: String) {
        var s = settings
        s.setHex(hex, for: colorZone)
        s.mode = .solid
        settings = s
    }

    func applyPreset(_ hex: String) {
        settings.colorHex = hex
        settings.mode = .solid
    }

    func saveCurrentAsPreset() {
        let hex = settings.colorHex.lowercased()
        guard !settings.presets.contains(where: { $0.lowercased() == hex }) else { return }
        settings.presets.append(hex)
    }
}
