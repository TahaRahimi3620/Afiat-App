//
//  Theme.swift
//  Afiat
//
//  Colours, accent themes and light/dark handling
//

import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }
}

// MARK: - Appearance

enum AppearanceMode: String, Codable, CaseIterable, Identifiable {
    case light, dark, auto

    var id: String { rawValue }

    var title: String {
        switch self {
        case .light: return "روشن"
        case .dark: return "تاریک"
        case .auto: return "خودکار"
        }
    }
}

// MARK: - Accent theme

enum ThemeColor: String, Codable, CaseIterable, Identifiable {
    case green, blue, gold, mono, red

    var id: String { rawValue }

    var title: String {
        switch self {
        case .green: return "سبز"
        case .blue: return "آبی"
        case .gold: return "طلایی"
        case .mono: return "خاکستری"
        case .red: return "قرمز"
        }
    }

    func colors(dark: Bool) -> [Color] {
        switch self {
        case .green:
            return [Color(hex: 0xB5E61D), Color(hex: 0x8FC016), Color(hex: 0x041008)]
        case .blue:
            return [Color(hex: 0x3B9CFF), Color(hex: 0x2070D8), Color(hex: 0x03101F)]
        case .gold:
            return [Color(hex: 0xE8B923), Color(hex: 0xB88A10), Color(hex: 0x1A1200)]
        case .mono:
            return dark
                ? [Color(hex: 0xF2F2F2), Color(hex: 0xBDBDBD), Color(hex: 0x0A0A0A)]
                : [Color(hex: 0x232323), Color(hex: 0x6B6B6B), Color(hex: 0xFFFFFF)]
        case .red:
            return [Color(hex: 0xFF3B3B), Color(hex: 0xB81212), Color(hex: 0x140202)]
        }
    }

    var swatch: LinearGradient {
        let pair = colors(dark: true)
        return LinearGradient(colors: [pair[0], pair[1]], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

// MARK: - Palette

struct Palette {
    var isLight: Bool
    var bg1: Color
    var bg2: Color
    var text: Color
    var muted: Color
    var card: Color
    var border: Color
    var accent: Color
    var accent2: Color
    var accentInk: Color
    var danger: Color

    var background: LinearGradient {
        LinearGradient(colors: [bg1, bg2], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    var accentGradient: LinearGradient {
        LinearGradient(colors: [accent, accent2], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    var fieldFill: Color {
        isLight ? Color.black.opacity(0.05) : Color.white.opacity(0.06)
    }

    var track: Color {
        isLight ? Color.black.opacity(0.09) : Color.white.opacity(0.12)
    }

    static func make(appearance: AppearanceMode, theme: ThemeColor, scheme: ColorScheme) -> Palette {
        let dark = appearance == .dark || (appearance == .auto && scheme == .dark)
        let colors = theme.colors(dark: dark)
        return Palette(
            isLight: !dark,
            bg1: dark ? Color(hex: 0x0A0A0A) : Color(hex: 0xF4F5F2),
            bg2: dark ? Color(hex: 0x0E0E0E) : Color(hex: 0xE9EBE6),
            text: dark ? Color(hex: 0xF5F5F5) : Color(hex: 0x111111),
            muted: dark ? Color(hex: 0xF5F5F5).opacity(0.55) : Color(hex: 0x111111).opacity(0.6),
            card: dark ? Color(hex: 0x141414) : Color(hex: 0xFFFFFF),
            border: dark ? Color.white.opacity(0.08) : Color.black.opacity(0.08),
            accent: colors[0],
            accent2: colors[1],
            accentInk: colors[2],
            danger: Color(hex: 0xFF4D5E)
        )
    }

    static let preview = Palette.make(appearance: .dark, theme: .green, scheme: .dark)
}

private struct PaletteKey: EnvironmentKey {
    static let defaultValue = Palette.preview
}

extension EnvironmentValues {
    var palette: Palette {
        get { self[PaletteKey.self] }
        set { self[PaletteKey.self] = newValue }
    }
}

// MARK: - Typography

extension Font {
    static func fa(_ size: CGFloat, bold: Bool = false) -> Font {
        .custom(bold ? "Vazirmatn-Bold" : "Vazirmatn-Regular", fixedSize: size)
    }
}
