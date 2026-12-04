//
//  Charts.swift
//  Afiat
//
//  Lightweight line and bar charts
//

import SwiftUI
import Foundation

struct LineChart: View {

    @Environment(\.palette) private var pal

    let points: [Double]
    var average: [Double] = []
    var shade = true

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Canvas { context, size in
                    let line = linePath(size: size)
                    if shade, let area = areaPath(size: size) {
                        context.fill(
                            area,
                            with: .linearGradient(
                                Gradient(colors: [
                                    pal.accent.opacity(0.28),
                                    pal.accent.opacity(0.02)
                                ]),
                                startPoint: .zero,
                                endPoint: CGPoint(x: 0, y: size.height)
                            )
                        )
                    }
                    if !line.isEmpty {
                        context.stroke(
                            line,
                            with: .color(pal.accent),
                            style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round)
                        )
                    }
                    for point in dotPoints(size: size) {
                        let rect = CGRect(x: point.x - 2.5, y: point.y - 2.5, width: 5, height: 5)
                        context.fill(Path(ellipseIn: rect), with: .color(pal.accent))
                    }
                    if let dashed = averagePath(size: size) {
                        context.stroke(
                            dashed,
                            with: .color(pal.muted),
                            style: StrokeStyle(lineWidth: 1.5, dash: [5, 4])
                        )
                    }
                }

                if points.isEmpty {
                    Text("داده‌ای برای نمایش نیست")
                        .font(.fa(12))
                        .foregroundStyle(pal.muted)
                }
            }
            .frame(height: 132)

            if points.count > 1 {
                HStack {
                    Text(FA.one(points.first ?? 0))
                    Spacer()
                    Text(FA.one(points.last ?? 0))
                }
                .font(.fa(10))
                .foregroundStyle(pal.muted)
            }
        }
    }

    // MARK: - Geometry

    private func bounds() -> (low: Double, high: Double) {
        let values = points + average
        let low = (values.min() ?? 0) - 1
        let high = max(values.max() ?? 1, low + 2)
        return (low, high)
    }

    private func location(_ index: Int, _ value: Double, _ size: CGSize) -> CGPoint {
        let inset: CGFloat = 6
        let bounds = bounds()
        let span = max(1, bounds.high - bounds.low)
        let step = points.count > 1 ? (size.width - inset * 2) / CGFloat(points.count - 1) : 0
        return CGPoint(
            x: inset + CGFloat(index) * step,
            y: size.height - inset - CGFloat((value - bounds.low) / span) * (size.height - inset * 2)
        )
    }

    private func linePath(size: CGSize) -> Path {
        var path = Path()
        guard points.count > 1 else { return path }
        for (index, value) in points.enumerated() {
            let point = location(index, value, size)
            if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        return path
    }

    private func areaPath(size: CGSize) -> Path? {
        guard points.count > 1 else { return nil }
        var path = linePath(size: size)
        let last = location(points.count - 1, points[points.count - 1], size)
        let first = location(0, points[0], size)
        path.addLine(to: CGPoint(x: last.x, y: size.height))
        path.addLine(to: CGPoint(x: first.x, y: size.height))
        path.closeSubpath()
        return path
    }

    private func averagePath(size: CGSize) -> Path? {
        guard average.count > 1 else { return nil }
        var path = Path()
        for (index, value) in average.enumerated() {
            let point = location(index, value, size)
            if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        return path
    }

    private func dotPoints(size: CGSize) -> [CGPoint] {
        points.enumerated().map { location($0.offset, $0.element, size) }
    }
}

struct BarsChart: View {

    @Environment(\.palette) private var pal

    let values: [Double]
    var labels: [String] = []
    var goal: Double? = nil

    private struct Bar {
        let rect: CGRect
        let filled: Bool
    }

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                Canvas { context, size in
                    for bar in bars(size: size) {
                        context.fill(
                            Path(roundedRect: bar.rect, cornerRadius: 4),
                            with: .color(bar.filled ? pal.accent : pal.accent.opacity(0.55))
                        )
                    }
                    if let line = goalLine(size: size) {
                        context.stroke(
                            line,
                            with: .color(pal.muted.opacity(0.7)),
                            style: StrokeStyle(lineWidth: 1, dash: [3, 3])
                        )
                    }
                }

                if values.isEmpty || values.allSatisfy({ $0 == 0 }) {
                    Text("داده‌ای برای نمایش نیست")
                        .font(.fa(12))
                        .foregroundStyle(pal.muted)
                }
            }
            .frame(height: 110)

            if !labels.isEmpty {
                HStack(spacing: 2) {
                    ForEach(0..<labels.count, id: \.self) { index in
                        Text(labels[index])
                            .font(.fa(9))
                            .foregroundStyle(pal.muted)
                            .frame(maxWidth: .infinity)
                    }
                }
            }
        }
    }

    private func top() -> Double {
        max(values.max() ?? 1, goal ?? 0, 1)
    }

    private func bars(size: CGSize) -> [Bar] {
        guard !values.isEmpty else { return [] }
        let limit = top()
        let slot = size.width / CGFloat(values.count)
        let width = max(4, slot * 0.55)
        let target = goal

        return values.enumerated().map { pair in
            let height = max(2, CGFloat(pair.element / limit) * (size.height - 6))
            let x = slot * CGFloat(pair.offset) + (slot - width) / 2
            let rect = CGRect(x: x, y: size.height - height, width: width, height: height)
            return Bar(rect: rect, filled: pair.element >= (target ?? .infinity))
        }
    }

    private func goalLine(size: CGSize) -> Path? {
        guard let goal, goal > 0 else { return nil }
        let y = size.height - CGFloat(goal / top()) * (size.height - 4) - 2
        var path = Path()
        path.move(to: CGPoint(x: 0, y: y))
        path.addLine(to: CGPoint(x: size.width, y: y))
        return path
    }
}
