import XCTest
@testable import GlowCastCore

final class ColorZoneTests: XCTestCase {
    let red = RGBColor(r: 255, g: 0, b: 0)
    let blue = RGBColor(r: 0, g: 0, b: 255)

    func testZonesMatchByDefault() {
        let s = AppSettings.default
        XCTAssertNil(s.lowerColorHex)
        XCTAssertEqual(s.lowerColor, s.color)
        XCTAssertEqual(s.hex(for: .both), s.colorHex)
        XCTAssertEqual(s.hex(for: .lower), s.colorHex)
    }

    func testSettingOneZoneKeepsTheOther() {
        var s = AppSettings.default
        s.setHex("ff0000", for: .upper)
        XCTAssertEqual(s.color, red)
        XCTAssertEqual(s.lowerColor, AppSettings.default.color)
        s.setHex("0000ff", for: .lower)
        XCTAssertEqual(s.color, red)
        XCTAssertEqual(s.lowerColor, blue)
        XCTAssertNil(s.hex(for: .both))
    }

    func testSettingBothClearsLower() {
        var s = AppSettings.default
        s.setHex("0000ff", for: .lower)
        s.setHex("ff0000", for: .both)
        XCTAssertNil(s.lowerColorHex)
        XCTAssertEqual(s.lowerColor, red)
    }

    func testLoadsSettingsSavedBeforeZonesExisted() throws {
        let old = #"{"mode":"wave","colorHex":"ff0000","brightness":40,"speed":50,"isOn":true,"launchAtLogin":false,"presets":[]}"#
        let s = try JSONDecoder().decode(AppSettings.self, from: Data(old.utf8))
        XCTAssertEqual(s.mode, .wave)
        XCTAssertEqual(s.lowerColor, red)
    }

    private func colors(_ mode: LightingMode, time: Double, leds: Int) -> [RGBColor] {
        Animator.colors(mode: mode, base: red, lower: blue, brightness: 100, speed: 50,
                        on: true, time: time, ledCount: leds)
    }

    func testSolidSplitsInHalf() {
        XCTAssertEqual(colors(.solid, time: 0, leds: 2), [red, blue])
        let c = colors(.solid, time: 0, leds: 108)
        XCTAssertTrue(c.prefix(54).allSatisfy { $0 == red })
        XCTAssertTrue(c.suffix(54).allSatisfy { $0 == blue })
    }

    func testBaseColorEffectsKeepZoneColors() {
        for mode in [LightingMode.breathing, .pulse] {
            let peak = Animator.period(forSpeed: 50, mode: mode) / 2
            XCTAssertEqual(colors(mode, time: peak, leds: 2), [red, blue], mode.rawValue)
        }
        XCTAssertEqual(colors(.strobe, time: 0, leds: 2), [red, blue])
        // Wave: each half peaks half a period apart, in its own color.
        let period = Animator.period(forSpeed: 50, mode: .wave)
        XCTAssertEqual(colors(.wave, time: 0, leds: 2), [red, .black])
        XCTAssertEqual(colors(.wave, time: period / 2, leds: 2), [.black, blue])
    }

    func testHueSaturationRoundTrip() {
        for hex in ["ff0000", "00ff00", "0000ff", "ff00aa", "ffe0b2", "06ffd4", "ffffff"] {
            let c = RGBColor(hex: hex)!
            let hs = c.hueSaturation
            XCTAssertEqual(RGBColor(hue: hs.hue, saturation: hs.saturation, value: 1), c, hex)
        }
        XCTAssertEqual(RGBColor.black.hueSaturation.saturation, 0)
    }
}
