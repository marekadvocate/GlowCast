import XCTest
@testable import GlowCastCore

final class QuadCastSTests: XCTestCase {
    let red = RGBColor(r: 255, g: 0, b: 0)
    let blue = RGBColor(r: 0, g: 0, b: 255)

    func testHeaderPacket() {
        let h = QuadCastSProtocol.headerPacket()
        XCTAssertEqual(h.count, 64)
        XCTAssertEqual(Array(h.prefix(9)), [0x04, 0xf2, 0, 0, 0, 0, 0, 0, 0x01])
        XCTAssertEqual(Array(h.suffix(55)), Array(repeating: 0, count: 55))
    }

    func testSequenceMatchesBytesAcceptedByDevice() {
        let seq = QuadCastSProtocol.sequence(colors: [RGBColor(r: 0, g: 255, b: 0x40),
                                                      RGBColor(r: 0x80, g: 0, b: 255)])
        XCTAssertEqual(seq.count, 2)
        XCTAssertEqual(seq[0], QuadCastSProtocol.headerPacket())
        XCTAssertEqual(seq[1].count, 64)
        XCTAssertEqual(Array(seq[1].prefix(8)), [0x81, 0x00, 0xff, 0x40, 0x81, 0x80, 0x00, 0xff])
        XCTAssertEqual(Array(seq[1].suffix(56)), Array(repeating: 0, count: 56))
    }

    func testMissingZonesAreBlackAndExtrasIgnored() {
        XCTAssertEqual(QuadCastSProtocol.sequence(colors: [])[1],
                       QuadCastSProtocol.colorPacket(upper: .black, lower: .black))
        XCTAssertEqual(QuadCastSProtocol.sequence(colors: [red])[1],
                       QuadCastSProtocol.colorPacket(upper: red, lower: .black))
        XCTAssertEqual(QuadCastSProtocol.sequence(colors: [red, blue, red])[1],
                       QuadCastSProtocol.colorPacket(upper: red, lower: blue))
    }

    private func zones(_ mode: LightingMode, on: Bool = true, time: Double = 0) -> [RGBColor] {
        Animator.colors(mode: mode, base: red, brightness: 100, speed: 50, on: on, time: time,
                        ledCount: QuadCastSProtocol.zoneCount)
    }

    func testEveryModeYieldsOneColorPerZone() {
        for mode in LightingMode.allCases {
            XCTAssertEqual(zones(mode, time: 1.3).count, 2, mode.rawValue)
        }
    }

    func testOffAndSolid() {
        XCTAssertEqual(zones(.solid, on: false), [.black, .black])
        XCTAssertEqual(zones(.solid), [red, red])
    }

    func testPoliceSplitsZonesAndSwaps() {
        let period = Animator.period(forSpeed: 50, mode: .police)
        XCTAssertEqual(zones(.police), [red, blue])
        XCTAssertEqual(zones(.police, time: period * 1.5), [blue, red])
    }

    func testRainbowAndWaveDifferBetweenZones() {
        for mode in [LightingMode.rainbow, .wave] {
            let c = zones(mode)
            XCTAssertNotEqual(c[0], c[1], mode.rawValue)
        }
    }
}
