import Foundation

/// Lighting protocol of the original HyperX QuadCast S (Kingston-branded).
///
/// Unlike the 2 S, it has two color zones and takes 64-byte HID feature reports
/// over the USB control endpoint. Its lighting interface gets no macOS HID driver,
/// so it has to be reached through IOUSBHost rather than IOHIDManager.
public enum QuadCastSProtocol {
    public static let vendorID = 0x0951
    public static let productID = 0x171f       // lighting controller (audio is 0x171d)
    public static let interfaceNumber = 0

    public static let packetSize = 64
    public static let zoneCount = 2            // upper, lower
    /// Frame spacing verified on hardware.
    public static let frameInterval = 0.055

    // HID SET_REPORT: class request to the interface, feature report, id 0.
    public static let requestType: UInt8 = 0x21
    public static let request: UInt8 = 0x09
    public static let requestValue: UInt16 = 0x0300

    /// Announces one live color command.
    public static func headerPacket() -> [UInt8] {
        var p = [UInt8](repeating: 0, count: packetSize)
        p[0] = 0x04
        p[1] = 0xf2
        p[8] = 0x01
        return p
    }

    public static func colorPacket(upper: RGBColor, lower: RGBColor) -> [UInt8] {
        var p = [UInt8](repeating: 0, count: packetSize)
        p.replaceSubrange(0..<8, with: [0x81, upper.r, upper.g, upper.b,
                                        0x81, lower.r, lower.g, lower.b])
        return p
    }

    /// Packets for one frame. Missing zones are black; extra colors are ignored.
    public static func sequence(colors: [RGBColor]) -> [[UInt8]] {
        [headerPacket(), colorPacket(upper: colors.first ?? .black,
                                     lower: colors.dropFirst().first ?? .black)]
    }
}
