//
//  Components.swift
//  Afiat
//
//  Cards, pills, chips and small shared pieces
//

import SwiftUI
import Foundation

// MARK: - Card

struct Card<Content: View>: View {
    @Environment(\.palette) private var pal

    let padding: CGFloat
    private let content: Content

    init(padding: CGFloat = 16, @ViewBuilder content: () -> Content) {
        self.padding = padding
        self.content = content()
    }

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(pal.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(pal.border, lineWidth: 1)
            )
            .shadow(color: .black.opacity(pal.isLight ? 0.06 : 0.4), radius: 16, x: 0, y: 10)
    }
}

// MARK: - Titles

struct CardTitle: View {
    @Environment(\.palette) private var pal

    let text: String
    var trailing: AnyView? = nil

    var body: some View {
        HStack(alignment: .center, spacing: 8) {
            Text(text)
                .font(.fa(16, bold: true))
                .foregroundStyle(pal.text)
            Spacer(minLength: 8)
            if let trailing { trailing }
        }
    }
}

struct Subtitle: View {
    @Environment(\.palette) private var pal

    let text: String
    var size: CGFloat = 12

    var body: some View {
        Text(text)
            .font(.fa(size))
            .foregroundStyle(pal.muted)
            .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - Buttons

struct SoftButtonStyle: ButtonStyle {
    @Environment(\.palette) private var pal

    var primary = false
    var small = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.fa(small ? 13 : 15, bold: primary))
            .foregroundStyle(primary ? pal.accentInk : pal.text)
            .lineLimit(1)
            .padding(.horizontal, small ? 12 : 16)
            .padding(.vertical, small ? 7 : 10)
            .background(
                Capsule(style: .continuous)
                    .fill(
                        primary
                            ? AnyShapeStyle(pal.accentGradient)
                            : AnyShapeStyle(pal.card)
                    )
            )
            .overlay(
                Capsule(style: .continuous)
                    .stroke(primary ? Color.clear : pal.border, lineWidth: 1)
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.snappy(duration: 0.18), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == SoftButtonStyle {
    static var soft: SoftButtonStyle { SoftButtonStyle() }
    static var softPrimary: SoftButtonStyle { SoftButtonStyle(primary: true) }
    static var softSmall: SoftButtonStyle { SoftButtonStyle(small: true) }
}

struct ThinButtonStyle: ButtonStyle {
    @Environment(\.palette) private var pal

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.fa(13))
            .foregroundStyle(pal.text)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(pal.fieldFill)
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
    }
}

extension ButtonStyle where Self == ThinButtonStyle {
    static var thin: ThinButtonStyle { ThinButtonStyle() }
}

struct IconButton: View {
    @Environment(\.palette) private var pal

    let symbol: String
    var size: CGFloat = 30
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size * 0.44, weight: .semibold))
                .foregroundStyle(pal.text)
                .frame(width: size, height: size)
                .background(Circle().fill(pal.fieldFill))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Chips

struct Chip: View {
    @Environment(\.palette) private var pal

    let title: String
    let subtitle: String?
    var isOn = false
    let action: () -> Void

    init(_ title: String, subtitle: String? = nil, isOn: Bool = false, action: @escaping () -> Void) {
        self.title = title
        self.subtitle = subtitle
        self.isOn = isOn
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Text(title)
                    .font(.fa(13, bold: isOn))
                    .lineLimit(1)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.fa(10))
                        .opacity(isOn ? 0.75 : 0.9)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
            }
            .foregroundStyle(isOn ? pal.accentInk : pal.text)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity)
            .background(
                Capsule(style: .continuous)
                    .fill(isOn ? AnyShapeStyle(pal.accentGradient) : AnyShapeStyle(pal.fieldFill))
            )
            .overlay(
                Capsule(style: .continuous)
                    .stroke(isOn ? Color.clear : pal.border, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Bars and rings

struct BarProgress: View {
    @Environment(\.palette) private var pal

    let value: Double
    var height: CGFloat = 9

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(pal.track)
                Capsule()
                    .fill(pal.accentGradient)
                    .frame(width: max(0, min(1, value)) * proxy.size.width)
            }
        }
        .frame(height: height)
        .animation(.easeOut(duration: 0.5), value: value)
    }
}

struct MetricBar: View {
    @Environment(\.palette) private var pal

    let title: String
    let value: Double
    let goal: Double
    let unit: String
    var digits: Int = 0

    private var valueText: String {
        digits > 0 ? FA.one(value) : FA.whole(value)
    }

    private var goalText: String {
        digits > 0 ? FA.one(goal) : FA.whole(goal)
    }

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Text(title).font(.fa(13)).foregroundStyle(pal.text)
                Spacer()
                Text("\(valueText) / \(goalText) \(unit)")
                    .font(.fa(12))
                    .foregroundStyle(pal.muted)
            }
            BarProgress(value: goal > 0 ? value / goal : 0)
        }
    }
}

struct ProgressRing: View {
    @Environment(\.palette) private var pal

    let value: Double
    let label: String
    var size: CGFloat = 90

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                Circle()
                    .stroke(pal.track, lineWidth: 9)
                Circle()
                    .trim(from: 0, to: max(0.002, min(1, value)))
                    .stroke(
                        pal.accentGradient,
                        style: StrokeStyle(lineWidth: 9, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .animation(.easeOut(duration: 0.8), value: value)
                Text(FA.digits(Int((value * 100).rounded())) + "٪")
                    .font(.fa(14, bold: true))
                    .foregroundStyle(pal.text)
            }
            .frame(width: size, height: size)
            Text(label)
                .font(.fa(12))
                .foregroundStyle(pal.muted)
        }
    }
}

// MARK: - Inputs

struct InputStyle: ViewModifier {
    @Environment(\.palette) private var pal

    func body(content: Content) -> some View {
        content
            .font(.fa(16))
            .foregroundStyle(pal.text)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(pal.fieldFill)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(pal.border, lineWidth: 1)
            )
    }
}

extension View {
    func inputStyle() -> some View { modifier(InputStyle()) }
}

struct LabeledField<Content: View>: View {
    let title: String
    private let content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .trailing, spacing: 5) {
            Text(title)
                .font(.fa(12))
                .foregroundStyle(.secondary)
            content
        }
    }
}

// MARK: - Rows

struct InfoRow: View {
    @Environment(\.palette) private var pal

    let title: String
    let detail: String
    var tint: Color? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        let row = HStack(spacing: 10) {
            Text(title)
                .font(.fa(13))
                .foregroundStyle(pal.text)
            Spacer(minLength: 8)
            Text(detail)
                .font(.fa(12))
                .foregroundStyle(tint ?? pal.muted)
                .multilineTextAlignment(.trailing)
        }
        .padding(.vertical, 7)

        if let action {
            Button(action: action) { row.contentShape(Rectangle()) }
                .buttonStyle(.plain)
        } else {
            row
        }
    }
}

struct StatBlock: View {
    @Environment(\.palette) private var pal

    let title: String
    let value: String
    let detail: String
    var big = false

    var body: some View {
        VStack(alignment: .trailing, spacing: 2) {
            Text(title).font(.fa(12)).foregroundStyle(pal.muted)
            Text(value)
                .font(.fa(big ? 30 : 24, bold: true))
                .foregroundStyle(pal.text)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(detail)
                .font(.fa(11))
                .foregroundStyle(pal.muted)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
