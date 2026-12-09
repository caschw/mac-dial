import AppKit
import MacDialKit
import SwiftUI

enum MacDialIcon {
    static let scrollableList = DialMode.scrollIcon
    static let scrollableListScale: CGFloat = 2.0

    static func image(named name: String, accessibilityDescription: String? = nil,
                      configuration: NSImage.SymbolConfiguration? = nil) -> NSImage? {
        if name == scrollableList {
            let palette = NSImage.SymbolConfiguration(
                paletteColors: [.black, .controlAccentColor, .gray]
            )
            guard let source = NSImage(named: NSImage.Name(name))?.copy() as? NSImage,
                  let image = source.withSymbolConfiguration(configuration?.applying(palette) ?? palette) else {
                NSLog("MacDial: unable to configure bundled symbol %@", name)
                return nil
            }
            image.isTemplate = false
            // This square asset is also used in menu rows and the fixed-height status bar.
            image.size = NSSize(width: 18, height: 18)
            image.accessibilityDescription = accessibilityDescription
            return image
        }
        let image = NSImage(systemSymbolName: name, accessibilityDescription: accessibilityDescription)
        if let configuration {
            return image?.withSymbolConfiguration(configuration)
        }
        return image
    }
}

struct MacDialIconView: View {
    let name: String
    var primary: Color = .primary
    var top: Color = .black
    var accent: Color = .accentColor
    var tertiary: Color = .gray

    var body: some View {
        if name == MacDialIcon.scrollableList {
            Image(name)
                .symbolRenderingMode(.palette)
                .foregroundStyle(top, accent, tertiary)
                .scaleEffect(MacDialIcon.scrollableListScale)
        } else {
            Image(systemName: name)
                .foregroundStyle(primary)
        }
    }
}
