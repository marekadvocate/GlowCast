import Foundation

/// Which part of the mic a color applies to.
public enum ColorZone: String, CaseIterable, Sendable {
    case both, upper, lower
}

public struct AppSettings: Codable, Equatable, Sendable {
    public var mode: LightingMode
    public var colorHex: String          // whole mic, or upper half if lowerColorHex is set
    public var lowerColorHex: String?    // nil = same as colorHex
    public var brightness: Int   // 0...100
    public var speed: Int        // 0...100
    public var isOn: Bool
    public var launchAtLogin: Bool
    public var presets: [String]

    public init(mode: LightingMode, colorHex: String, lowerColorHex: String? = nil, brightness: Int, speed: Int,
                isOn: Bool, launchAtLogin: Bool, presets: [String]) {
        self.mode = mode; self.colorHex = colorHex; self.lowerColorHex = lowerColorHex; self.brightness = brightness
        self.speed = speed; self.isOn = isOn; self.launchAtLogin = launchAtLogin
        self.presets = presets
    }

    public static let `default` = AppSettings(
        mode: .solid, colorHex: "06b6d4", brightness: 100, speed: 50,
        isOn: true, launchAtLogin: false,
        presets: ["06b6d4", "4b0082", "ffe0b2", "06ffd4"]
    )

    public var color: RGBColor { RGBColor(hex: colorHex) ?? .black }
    public var lowerColor: RGBColor { RGBColor(hex: lowerColorHex ?? colorHex) ?? .black }

    /// The color a zone shows, or nil for `.both` when the halves differ.
    public func hex(for zone: ColorZone) -> String? {
        switch zone {
        case .upper: return colorHex
        case .lower: return lowerColorHex ?? colorHex
        case .both: return color == lowerColor ? colorHex : nil
        }
    }

    public mutating func setHex(_ hex: String, for zone: ColorZone) {
        switch zone {
        case .both:
            colorHex = hex
            lowerColorHex = nil
        case .upper:
            lowerColorHex = lowerColorHex ?? colorHex   // keep the lower half as it was
            colorHex = hex
        case .lower:
            lowerColorHex = hex
        }
    }
}
