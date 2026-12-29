import Foundation
import IOKit
import IOUSBHost
import GlowCastCore

/// Drives the original QuadCast S through IOUSBHost.
///
/// All USB work happens on a private queue. While disconnected it looks for the
/// mic every `scanInterval`; an unplug (or sleep) shows up as a failed send, which
/// drops the connection and lets scanning find the mic again.
@MainActor
final class QuadCastSDevice {
    private(set) var state: HIDDevice.State = .disconnected {
        didSet { if state != oldValue { onStateChange?(state) } }
    }
    var onStateChange: ((HIDDevice.State) -> Void)?

    private let link = USBLink()
    private var busy = false
    private var nextScan = Date.distantPast
    private let scanInterval: TimeInterval = 2

    /// Called once per frame by the engine. Skips the frame if the last is still in flight.
    func update(colors: [RGBColor]) {
        guard !busy else { return }
        let connected = state == .connected
        if !connected {
            guard Date() >= nextScan else { return }
            nextScan = Date().addingTimeInterval(scanInterval)
        }
        busy = true
        let packets = QuadCastSProtocol.sequence(colors: colors)
        link.queue.async { [link] in
            let result: HIDDevice.State = connected ? link.send(packets) : link.open()
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    self.busy = false
                    self.state = result
                }
            }
        }
    }
}

/// Owns the USB interface. Only touch it from `queue`.
private final class USBLink: @unchecked Sendable {
    let queue = DispatchQueue(label: "glowcast.quadcast-s")
    private var interface: IOUSBHostInterface?

    func open() -> HIDDevice.State {
        let matching: [String: Any] = [
            kIOProviderClassKey: "IOUSBHostInterface",
            "idVendor": QuadCastSProtocol.vendorID,
            "idProduct": QuadCastSProtocol.productID,
            "bInterfaceNumber": QuadCastSProtocol.interfaceNumber,
            "bConfigurationValue": 1,
        ]
        let service = IOServiceGetMatchingService(kIOMainPortDefault, matching as CFDictionary)
        guard service != 0 else { return .disconnected }
        defer { IOObjectRelease(service) }
        do {
            interface = try IOUSBHostInterface(__ioService: service, options: [],
                                               queue: nil, interestHandler: nil)
            NSLog("GlowCast: QuadCast S connected")
            return .connected
        } catch {
            NSLog("GlowCast: QuadCast S open failed: \(error)")
            return .error(String(format: "open 0x%08x", UInt32(truncatingIfNeeded: (error as NSError).code)))
        }
    }

    func send(_ packets: [[UInt8]]) -> HIDDevice.State {
        guard let interface else { return .disconnected }
        for packet in packets {
            let request = IOUSBDeviceRequest(
                bmRequestType: QuadCastSProtocol.requestType,
                bRequest: QuadCastSProtocol.request,
                wValue: QuadCastSProtocol.requestValue,
                wIndex: UInt16(QuadCastSProtocol.interfaceNumber),
                wLength: UInt16(packet.count))
            var sent = 0
            do {
                try interface.__send(request, data: NSMutableData(data: Data(packet)),
                                     bytesTransferred: &sent, completionTimeout: 1)
            } catch {
                NSLog("GlowCast: QuadCast S send failed: \(error)")
                interface.destroy()
                self.interface = nil
                return .disconnected
            }
        }
        return .connected
    }
}
