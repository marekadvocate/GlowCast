import Foundation
import GlowCastCore

@MainActor
final class DriverEngine {
    private let hid: HIDDevice
    private let quadCastS: QuadCastSDevice
    private var timer: DispatchSourceTimer?
    private var startTime = Date()

    /// The engine pulls current settings each frame.
    var settingsProvider: () -> AppSettings = { .default }

    init(hid: HIDDevice, quadCastS: QuadCastSDevice) {
        self.hid = hid
        self.quadCastS = quadCastS
    }

    func start() {
        startTime = Date()
        reschedule()
    }

    /// The QuadCast S runs at its own, slower frame rate. Call when it connects or drops.
    func reschedule() {
        stop()
        let interval = quadCastS.state == .connected && hid.state != .connected
            ? QuadCastSProtocol.frameInterval : 0.033
        let t = DispatchSource.makeTimerSource(queue: .main)
        t.schedule(deadline: .now(), repeating: interval, leeway: .milliseconds(5))
        t.setEventHandler { [weak self] in self?.tick() }
        t.resume()
        timer = t
    }

    func stop() { timer?.cancel(); timer = nil }

    private func tick() {
        let s = settingsProvider()
        let time = Date().timeIntervalSince(startTime)
        func colors(_ count: Int) -> [RGBColor] {
            Animator.colors(mode: s.mode, base: s.color, lower: s.lowerColor, brightness: s.brightness,
                            speed: s.speed, on: s.isOn, time: time, ledCount: count)
        }
        if hid.state == .connected {
            for packet in PacketBuilder.sequence(colors: colors(QS2SProtocol.ledCount)) {
                hid.send(packet: packet)
            }
        }
        quadCastS.update(colors: colors(QuadCastSProtocol.zoneCount))
    }
}
