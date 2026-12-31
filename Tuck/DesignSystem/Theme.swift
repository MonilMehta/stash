import SwiftUI

/// Cobalt ink on cool mist, with butter-yellow luggage tags that always and only mean "where it is".
/// The icon's sky and red dot appear only in artwork.
enum Theme {
    /// Links, icons and selection on the sky and on cards.
    static let accent = Color(light: 0x2438E0, dark: 0x7C8CFF)
    /// Pair filled controls with a fixed foreground in both appearances.
    static let accentFill = Color(light: 0x2438E0, dark: 0x3A4DF0)
    static let onAccentFill = white
    /// The dot after "stash". Decoration only: it is too light to carry text.
    static let dot = Color(light: 0xFC5100, dark: 0xFF6A26)
    static let butter = Color(light: 0xFFD84D, dark: 0xFFD84D)
    /// Text and icons on butter, in both appearances.
    static let onButter = Color(light: 0x1B1A05, dark: 0x1B1A05)
    static let coral = Color(light: 0xD93A2B, dark: 0xFF7A6B)
    static let canvas = Color(light: 0xE8ECF4, dark: 0x090C1C)
    static let surface = Color(light: 0xF8FAFD, dark: 0x151A32)
    static let sunken = Color(light: 0xD9DFEC, dark: 0x0F1326)
    static let ink = Color(light: 0x0E1230, dark: 0xF1F3FF)
    static let inkSoft = Color(light: 0x535A7A, dark: 0xA3AAC9)
    static let white = Color.white
    /// The icon's own sky, the same in both appearances.
    /// LaunchSky in the asset catalog is the same color, for the launch screen.
    static let sky = Color(light: 0x83C8EE, dark: 0x83C8EE)
    static let paper = Color(light: 0xFFFFFF, dark: 0xF0F3FF)
    static let paperEdge = Color(light: 0xCCD3E3, dark: 0xA8B2CE)
    static let shadow = Color(light: 0x0E1230, dark: 0x020411)

    /// The compact picker uses one tint for both the focused field and today's selection.
    static func datePickerTint(for selection: Date, in calendar: Calendar) -> Color {
        guard calendar.isDateInToday(selection) else { return accent }
        // Keep the field legible while retaining contrast with the white day number.
        return accentFill.mix(with: accent, by: 0.35)
    }

    enum Space { static let xs = 4.0, s = 8.0, m = 16.0, l = 24.0, xl = 40.0 }
    enum Radius { static let s = 12.0, m = 20.0, l = 32.0 }
}

extension Font {
    /// Chunky rounded headings, like the sticker lettering. Everything else is plain SF.
    static func display(_ style: Font.TextStyle = .largeTitle) -> Font {
        .system(style, design: .rounded, weight: .heavy)
    }
}

/// One vocabulary of springs so the whole app moves like the same material.
enum Motion {
    static let press = Animation.spring(duration: 0.18, bounce: 0.3)
    static let snappy = Animation.spring(duration: 0.32, bounce: 0.22)
    static let settle = Animation.spring(duration: 0.55, bounce: 0.28)
    // The pocket catches the sticker. A spring would overshoot its opening.
    static let tuck = Animation.timingCurve(0.32, 0.08, 0.44, 1, duration: 0.36)
    static let drift = Animation.spring(duration: 0.9, bounce: 0.12)
    /// For the icon's things, which are cut off at the edge. Any overshoot would show the cut.
    static let slide = Animation.spring(duration: 0.5, bounce: 0)
    /// A sticker coming off the page. It leaves, so it gathers speed instead of settling.
    static let peel = Animation.timingCurve(0.5, 0, 0.8, 0.5, duration: 0.24)
    /// The launch sky opening onto the app.
    static let open = Animation.spring(duration: 0.5, bounce: 0.14)
    /// Use in place of any spring when Reduce Motion is on.
    static let reduced = Animation.easeOut(duration: 0.2)
}

extension Color {
    init(light: UInt32, dark: UInt32) {
        // UIKit also resolves dynamic colors on SwiftUI's async rendering thread.
        // A provider inheriting MainActor isolation traps during zoom transitions.
        let day = UIColor(hex: light)
        let night = UIColor(hex: dark)
        self.init(uiColor: UIColor { @Sendable traits in
            traits.userInterfaceStyle == .dark ? night : day
        })
    }
}

private extension UIColor {
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}
