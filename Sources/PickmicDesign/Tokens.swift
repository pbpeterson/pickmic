import SwiftUI

// Design tokens. SOURCE OF TRUTH: Figma file, page "1 - Design System" (names in comments are Figma variable names).
// OWNER: main. Agents must not change values; ask in REQUESTS.md.

public extension Color {
    /// `0xRRGGBB` plus an alpha from 0 to 1.
    init(hex: UInt32, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: alpha
        )
    }
}

public enum PK {
    // MARK: Colors (Semantic collection, mode "Dark"). Alpha values are exact: hex byte / 255.
    public enum Colors {
        public static let bgCanvas = Color(hex: 0x000000)                       // color/bg/canvas
        public static let bgSurface = Color(hex: 0x1C1C1E)                      // color/bg/surface
        public static let bgPopover = Color(hex: 0x2C2C2E, alpha: 0xE6 / 255)   // color/bg/popover
        public static let bgSubtle = Color(hex: 0xFFFFFF, alpha: 0x14 / 255)    // color/bg/subtle
        public static let bgHover = Color(hex: 0xFFFFFF, alpha: 0x1F / 255)     // color/bg/hover
        public static let bgDisabled = Color(hex: 0xFFFFFF, alpha: 0x1F / 255)  // color/bg/disabled
        public static let bgGlass = Color(hex: 0xFFFFFF, alpha: 0x24 / 255)     // color/bg/glass (Figma stand-in only; code uses system glass)
        public static let bgBrand = Color(hex: 0x0071E3)                        // color/bg/brand
        public static let bgBrandHover = Color(hex: 0x0067CF)                   // color/bg/brand-hover
        public static let bgBrandPressed = Color(hex: 0x0062C4)                 // color/bg/brand-pressed
        public static let bgBrandSubtle = Color(hex: 0x0A84FF, alpha: 0x33 / 255)   // color/bg/brand-subtle
        public static let bgSuccess = Color(hex: 0x30D158)                      // color/bg/success
        public static let bgSuccessSubtle = Color(hex: 0x30D158, alpha: 0x33 / 255) // color/bg/success-subtle

        public static let textPrimary = Color(hex: 0xFFFFFF, alpha: 0xD9 / 255)     // color/text/primary
        public static let textSecondary = Color(hex: 0xFFFFFF, alpha: 0x8C / 255)   // color/text/secondary
        public static let textPlaceholder = Color(hex: 0xFFFFFF, alpha: 0x59 / 255) // color/text/placeholder
        public static let textDisabled = Color(hex: 0xFFFFFF, alpha: 0x40 / 255)    // color/text/disabled
        public static let textOnBrand = Color(hex: 0xFFFFFF)                        // color/text/on-brand
        public static let textBrand = Color(hex: 0x409CFF)                          // color/text/brand
        public static let textDanger = Color(hex: 0xFF453A)                         // color/text/danger
        public static let textSuccess = Color(hex: 0x30D158)                        // color/text/success

        public static let borderDefault = Color(hex: 0xFFFFFF, alpha: 0x1A / 255)   // color/border/default
        public static let borderStrong = Color(hex: 0xFFFFFF, alpha: 0x33 / 255)    // color/border/strong
        public static let borderFocus = Color(hex: 0x0A84FF)                        // color/border/focus

        public static let iconDefault = Color(hex: 0xFFFFFF, alpha: 0xD9 / 255)     // color/icon/default
        public static let iconMuted = Color(hex: 0xFFFFFF, alpha: 0x8C / 255)       // color/icon/muted
        public static let iconBrand = Color(hex: 0x409CFF)                          // color/icon/brand
        public static let iconOnBrand = Color(hex: 0xFFFFFF)                        // color/icon/on-brand
    }

    // MARK: Spacing (Layout collection)
    public enum Space {
        public static let s0: CGFloat = 0
        public static let half: CGFloat = 2   // space/half
        public static let s1: CGFloat = 4
        public static let s2: CGFloat = 8
        public static let s3: CGFloat = 12
        public static let s4: CGFloat = 16
        public static let s5: CGFloat = 20
        public static let s6: CGFloat = 24
        public static let s8: CGFloat = 32
        public static let s10: CGFloat = 40
        public static let s12: CGFloat = 48
        public static let s16: CGFloat = 64
    }

    // MARK: Radius (Layout collection)
    public enum Radius {
        public static let sm: CGFloat = 6
        public static let md: CGFloat = 10
        public static let lg: CGFloat = 14
        public static let xl: CGFloat = 20
        public static let full: CGFloat = 999   // radius/full (capsule)
    }

    // MARK: Text styles (font SF Pro = the system font on macOS). Line heights are fixed pixel values.
    public struct TextStyle: Sendable, Equatable {
        public let size: CGFloat
        public let lineHeight: CGFloat
        public let weight: Font.Weight
        public var font: Font { .system(size: size, weight: weight) }
    }

    public enum Text {
        public static let displayL = TextStyle(size: 28, lineHeight: 36, weight: .bold)      // Display/L
        public static let heading1 = TextStyle(size: 20, lineHeight: 24, weight: .semibold)  // Heading/H1
        public static let heading2 = TextStyle(size: 15, lineHeight: 20, weight: .semibold)  // Heading/H2
        public static let heading3 = TextStyle(size: 13, lineHeight: 16, weight: .semibold)  // Heading/H3
        public static let bodyL = TextStyle(size: 15, lineHeight: 20, weight: .regular)      // Body/L
        public static let bodyM = TextStyle(size: 13, lineHeight: 16, weight: .regular)      // Body/M
        public static let bodyS = TextStyle(size: 12, lineHeight: 16, weight: .regular)      // Body/S
        public static let bodyXS = TextStyle(size: 11, lineHeight: 16, weight: .regular)     // Body/XS
        public static let labelL = TextStyle(size: 13, lineHeight: 16, weight: .medium)      // Label/L
        public static let labelM = TextStyle(size: 12, lineHeight: 16, weight: .medium)      // Label/M
        public static let labelS = TextStyle(size: 11, lineHeight: 16, weight: .medium)      // Label/S
    }

    // MARK: Elevation (effect style "Elevation/2": y 10, blur 30, black 40%). SwiftUI radius = blur / 2.
    public enum Elevation {
        public static let floatingShadow = Color(hex: 0x000000, alpha: 0x66 / 255)
        public static let floatingRadius: CGFloat = 15
        public static let floatingY: CGFloat = 10
    }

    // MARK: Component boxes (exact sizes in the Figma components)
    public enum Size {
        public static let popoverWidth: CGFloat = 320
        public static let popoverPadding: CGFloat = 8
        public static let popoverContentWidth: CGFloat = 304      // 320 - 2 * 8
        public static let automaticRowHeight: CGFloat = 48
        // The Figma component says 28, but every drawn screen measures 16 (one Heading/H3 line); the screens win.
        public static let sectionHeaderHeight: CGFloat = 16
        public static let menuItemHeight: CGFloat = 28
        public static let deviceRowHeight: CGFloat = 48
        public static let deviceCheckSlot: CGFloat = 20
        public static let deviceCheckIcon: CGFloat = 16
        public static let deviceIconCircle: CGFloat = 32
        public static let deviceIcon: CGFloat = 18
        public static let dividerHeight: CGFloat = 1
        public static let badgeHeight: CGFloat = 20
        public static let appIconInRow: CGFloat = 28
        public static let switchWidth: CGFloat = 38
        public static let switchHeight: CGFloat = 22
        public static let priorityRowHeight: CGFloat = 56
        public static let priorityGrip: CGFloat = 20
        public static let priorityNumberSlot: CGFloat = 16
        public static let settingRowHeight: CGFloat = 56
        public static let settingsContentWidth: CGFloat = 512     // 560 - 2 * 24
        public static let settingsWindowWidth: CGFloat = 560
        public static let menuBarIconWidth: CGFloat = 36
        public static let menuBarIconHeight: CGFloat = 24
        public static let buttonHeight: CGFloat = 28
        public static let popUpWidth: CGFloat = 168               // Figma "Pop-up button" (fixed in every state)
        public static let popUpHeight: CGFloat = 28
        public static let popUpChevron: CGFloat = 14
    }
}
