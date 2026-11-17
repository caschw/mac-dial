import AppKit
import MacDialKit
import SwiftUI

enum MacDialIcon {
    static let scrollableList = DialMode.scrollIcon
    static let scrollableListScale: CGFloat = 2.0
    static let dialSelectionScale: CGFloat = 1.08

    /// Optical correction for symbols shown in the radial dial.
    /// SF Symbols share a point size but not identical visible bounds.
    static func dialScale(for name: String) -> CGFloat {
        switch name {
        case "music.note", "pencil.tip":
            return 1.10
        case "plus.magnifyingglass", "arrow.left.arrow.right", "textformat.size":
            return 1.08
        case "speaker.wave.2.fill", "arrow.uturn.backward", "square.on.square",
             "circle.grid.2x2", "slider.horizontal.3":
            return 1.05
        default:
            return 1
        }
    }

    static func dialScale(for name: String, isSelected: Bool) -> CGFloat {
        dialScale(for: name) * (isSelected ? dialSelectionScale : 1)
    }

    static func image(named name: String, accessibilityDescription: String? = nil,
                      configuration: NSImage.SymbolConfiguration? = nil) -> NSImage? {
        if name == scrollableList {
            let palette = NSImage.SymbolConfiguration(
                paletteColors: [.black, .controlAccentColor, .gray]
            )
            guard let image = NSImage(named: NSImage.Name(name))?
                .withSymbolConfiguration(configuration?.applying(palette) ?? palette) else {
                NSLog("MacDial: unable to configure bundled symbol %@", name)
                return nil
            }
            image.isTemplate = false
            image.size = NSSize(width: image.size.width * scrollableListScale,
                                height: image.size.height * scrollableListScale)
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
