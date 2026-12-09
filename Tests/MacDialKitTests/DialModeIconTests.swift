import AppKit
import XCTest
@testable import MacDialKit

final class DialModeIconTests: XCTestCase {
    func testLegacyScrollIconMigratesToCustomSymbol() throws {
        let mode = DialMode(name: "Historic scroll mode", icon: "scroll")
        let encodedMode = try JSONSerialization.jsonObject(with: JSONEncoder().encode(mode))
        let data = try JSONSerialization.data(withJSONObject: ["modes": [encodedMode]])

        let config = try JSONDecoder().decode(DialConfig.self, from: data)

        var expected = mode
        expected.icon = DialMode.scrollIcon
        XCTAssertEqual(config.modes, [expected])
    }

    func testPreviousScrollSymbolsMigrateWithoutChangingOtherSettings() throws {
        for icon in ["scroll", "scrollable-list", "scroll-circular-arrows"] {
            var original = DialConfig()
            original.modes = [
                DialMode(name: "Custom scroll", icon: icon, enabled: false,
                         rotate: RotationBinding(.scrollHorizontal, speed: 2),
                         click: ClickBinding(.rightClick)),
                DialMode(name: "Custom volume", icon: "star.fill"),
            ]
            original.currentModeID = original.modes[1].id
            original.stepsPerRevolution = 45
            original.audioOutput.selectedUID = "selected-output"
            original.audioOutput.disable(AudioOutput(uid: "hidden-output", name: "Hidden", supportsVolume: true))
            original.volumeOutputModeIntroduced = false
            let data = try JSONEncoder().encode(original)
            var expected = original
            expected.modes[0].icon = DialMode.scrollIcon

            let decoded = try JSONDecoder().decode(DialConfig.self, from: data)

            XCTAssertEqual(decoded, expected, icon)
            let reloaded = try JSONDecoder().decode(DialConfig.self, from: JSONEncoder().encode(decoded))
            XCTAssertEqual(reloaded, decoded, icon)
        }
    }

    func testCurrentCustomAndUnrecognizedIconNamesRemainUnchanged() throws {
        for icon in ["dial.scrollable.list", "speaker.wave.2.fill", "custom-symbol",
                     "", "Scroll", "scrollable-list.custom"] {
            var original = DialConfig()
            original.modes = [DialMode(name: "My mode", icon: icon)]

            let decoded = try JSONDecoder().decode(DialConfig.self, from: JSONEncoder().encode(original))

            XCTAssertEqual(decoded, original, icon)
        }
    }

    func testLoadingPreviousSymbolDoesNotRewriteStoredDocument() throws {
        for icon in ["scroll", "scrollable-list", "scroll-circular-arrows"] {
            try checkStoredMigration(for: icon)
        }
    }

    private func checkStoredMigration(for icon: String) throws {
        let suiteName = "MacDialIconTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        var original = DialConfig()
        original.modes = [DialMode(name: "Scroll", icon: icon)]
        let data = try JSONEncoder().encode(original)
        defaults.set(data, forKey: DialConfigStorage.key)

        let storage = DialConfigStorage(defaults: defaults)

        XCTAssertNil(storage.recovery)
        XCTAssertEqual(storage.loadedConfig.modes.first?.icon, DialMode.scrollIcon)
        XCTAssertEqual(defaults.data(forKey: DialConfigStorage.key), data)
        try storage.save(storage.loadedConfig)
        let reloaded = DialConfigStorage(defaults: defaults)
        XCTAssertNil(reloaded.recovery)
        XCTAssertEqual(reloaded.loadedConfig, storage.loadedConfig)
    }

    func testLegacyIconMigrationPreservesProtectionOfUnknownSettings() throws {
        for icon in ["scroll", "scrollable-list", "scroll-circular-arrows"] {
            let suiteName = "MacDialIconTests.\(UUID().uuidString)"
            let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
            defer { defaults.removePersistentDomain(forName: suiteName) }
            var original = DialConfig()
            original.modes = [DialMode(name: "Scroll", icon: icon)]
            var document = try XCTUnwrap(
                JSONSerialization.jsonObject(with: JSONEncoder().encode(original)) as? [String: Any])
            document["futureSetting"] = true
            let data = try JSONSerialization.data(withJSONObject: document)
            defaults.set(data, forKey: DialConfigStorage.key)

            let storage = DialConfigStorage(defaults: defaults)

            XCTAssertEqual(storage.loadedConfig.modes.first?.icon, DialMode.scrollIcon, icon)
            XCTAssertEqual(storage.recovery?.originalData, data, icon)
            XCTAssertThrowsError(try storage.save(storage.loadedConfig)) { error in
                XCTAssertEqual(error as? DialConfigStorage.SaveError, .protectedSettings, icon)
            }
            XCTAssertEqual(defaults.data(forKey: DialConfigStorage.key), data, icon)
        }
    }

    func testMalformedLegacyIconDoesNotBypassSettingsProtection() throws {
        for invalidIcon in [nil, NSNull(), 42] as [Any?] {
            let suiteName = "MacDialIconTests.\(UUID().uuidString)"
            let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
            defer { defaults.removePersistentDomain(forName: suiteName) }
            var original = DialConfig()
            original.modes = [DialMode(name: "Historic scroll mode", icon: "scroll-circular-arrows")]
            var document = try XCTUnwrap(
                JSONSerialization.jsonObject(with: JSONEncoder().encode(original)) as? [String: Any])
            var modes = try XCTUnwrap(document["modes"] as? [[String: Any]])
            modes[0]["icon"] = invalidIcon
            document["modes"] = modes
            let data = try JSONSerialization.data(withJSONObject: document)
            defaults.set(data, forKey: DialConfigStorage.key)

            let storage = DialConfigStorage(defaults: defaults)

            XCTAssertNotNil(storage.recovery)
            XCTAssertEqual(storage.loadedConfig.modes.map(\.name), DialMode.defaults.map(\.name))
            XCTAssertFalse(storage.loadedConfig.modes.contains { $0.id == original.modes[0].id })
            XCTAssertThrowsError(try storage.save(storage.loadedConfig)) { error in
                XCTAssertEqual(error as? DialConfigStorage.SaveError, .protectedSettings)
            }
            XCTAssertEqual(defaults.data(forKey: DialConfigStorage.key), data)
        }
    }

    func testCompiledScrollSymbolRetainsThreeIndependentPaletteLayers() throws {
        let productsURL = Bundle(for: Self.self).bundleURL.deletingLastPathComponent()
        let appBundle = try XCTUnwrap(Bundle(url: productsURL.appendingPathComponent("Orbit.app")))
        let source = try XCTUnwrap(appBundle.image(forResource: DialMode.scrollIcon))
        let palette = NSImage.SymbolConfiguration(paletteColors: [.red, .green, .blue])

        for weight in [NSFont.Weight.regular, .semibold] {
            for pointSize in [12.0, 14.0, 17.0] {
                let configuration = NSImage.SymbolConfiguration(pointSize: pointSize, weight: weight)
                    .applying(palette)
                let image = try XCTUnwrap(source.withSymbolConfiguration(configuration))
                let bitmap = try XCTUnwrap(NSBitmapImageRep(
                    bitmapDataPlanes: nil, pixelsWide: 96, pixelsHigh: 96,
                    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
                let context = try XCTUnwrap(NSGraphicsContext(bitmapImageRep: bitmap))
                NSGraphicsContext.saveGraphicsState()
                NSGraphicsContext.current = context
                image.draw(at: CGPoint(x: 8, y: 8), from: .zero, operation: .sourceOver, fraction: 1)
                NSGraphicsContext.restoreGraphicsState()

                var layerPixels = [0, 0, 0]
                var layerRows = [0, 0, 0]
                for y in 0..<96 {
                    for x in 0..<96 {
                        let color = try XCTUnwrap(bitmap.colorAt(x: x, y: y)?.usingColorSpace(.deviceRGB))
                        guard color.alphaComponent > 0.5 else { continue }
                        let channels = [color.redComponent, color.greenComponent, color.blueComponent]
                        for layer in 0..<3 where channels[layer] > 0.8
                            && channels[(layer + 1) % 3] < 0.2 && channels[(layer + 2) % 3] < 0.2 {
                            layerPixels[layer] += 1
                            layerRows[layer] += y
                        }
                    }
                }
                XCTAssertTrue(layerPixels.allSatisfy { $0 > 0 },
                              "Missing palette layer at \(pointSize)pt, weight \(weight): \(layerPixels)")
                if layerPixels.allSatisfy({ $0 > 0 }) {
                    XCTAssertLessThan(Double(layerRows[0]) / Double(layerPixels[0]),
                                      Double(layerRows[1]) / Double(layerPixels[1]),
                                      "The first palette layer must be the top arrow")
                }
            }
        }
    }
}
