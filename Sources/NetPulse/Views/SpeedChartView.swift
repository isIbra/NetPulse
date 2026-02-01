import SwiftUI
import Charts

/// Renders a dual-series speed history chart.
/// Uses Swift Charts on macOS 14+ and a custom Path fallback on macOS 13.
struct SpeedChartView: View {
    let samples: [SpeedSample]

    var body: some View {
        Group {
            if #available(macOS 14.0, *) {
                nativeChart
            } else {
                fallbackChart
            }
        }
        .padding(4)
        .background(RoundedRectangle(cornerRadius: 8)
            .fill(Color(nsColor: .controlBackgroundColor).opacity(0.5)))
    }

    // MARK: - Swift Charts (macOS 14+)

    @available(macOS 14.0, *)
    private var nativeChart: some View {
        Chart {
            ForEach(samples) { s in
                AreaMark(x: .value("Time", s.timestamp),
                         y: .value("Speed", s.download))
                    .foregroundStyle(
                        LinearGradient(colors: [.blue.opacity(0.25), .blue.opacity(0.03)],
                                       startPoint: .top, endPoint: .bottom))
                    .interpolationMethod(.monotone)

                LineMark(x: .value("Time", s.timestamp),
                         y: .value("Speed", s.download))
                    .foregroundStyle(Color.blue.gradient)
                    .interpolationMethod(.monotone)

                LineMark(x: .value("Time", s.timestamp),
                         y: .value("Speed", s.upload),
                         series: .value("Type", "Upload"))
                    .foregroundStyle(Color.purple.gradient)
                    .interpolationMethod(.monotone)
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
            }
        }
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [2, 2]))
                    .foregroundStyle(.quaternary)
                AxisValueLabel(format: .dateTime.hour().minute())
                    .font(.caption2)
            }
        }
        .chartYAxis {
            AxisMarks(values: .automatic(desiredCount: 3)) { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [2, 2]))
                    .foregroundStyle(.quaternary)
                AxisValueLabel {
                    if let v = value.as(Double.self) {
                        Text(Formatters.formatSpeedCompact(v)).font(.caption2)
                    }
                }
            }
        }
        .chartLegend(.hidden)
    }

    // MARK: - Custom Path fallback (macOS 13)

    private var fallbackChart: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

            if samples.count < 2 {
                emptyState
            } else {
                ZStack {
                    gridLines(w: w, h: h)

                    pathLine(for: samples.map(\.download), size: geo.size, fill: true)
                        .fill(LinearGradient(
                            colors: [.blue.opacity(0.18), .blue.opacity(0.02)],
                            startPoint: .top, endPoint: .bottom))

                    pathLine(for: samples.map(\.download), size: geo.size, fill: false)
                        .stroke(Color.blue, lineWidth: 1.5)

                    pathLine(for: samples.map(\.upload), size: geo.size, fill: false)
                        .stroke(Color.purple,
                                style: StrokeStyle(lineWidth: 1.2, dash: [4, 3]))

                    // Mini legend
                    VStack {
                        HStack(spacing: 12) {
                            legendDot(color: .blue,   label: "↓")
                            legendDot(color: .purple, label: "↑")
                            Spacer()
                        }
                        Spacer()
                    }
                }
            }
        }
    }

    private var emptyState: some View {
        VStack {
            Spacer()
            HStack { Spacer(); Text("Collecting data…").font(.caption).foregroundStyle(.tertiary); Spacer() }
            Spacer()
        }
    }

    // MARK: Helpers

    private func gridLines(w: CGFloat, h: CGFloat) -> some View {
        Path { p in
            for i in 1..<4 {
                let y = h * CGFloat(i) / 4
                p.move(to: .init(x: 0, y: y))
                p.addLine(to: .init(x: w, y: y))
            }
        }
        .stroke(Color.gray.opacity(0.15),
                style: StrokeStyle(lineWidth: 0.5, dash: [2, 4]))
    }

    private func pathLine(for values: [Double], size: CGSize, fill: Bool) -> Path {
        guard values.count > 1 else { return Path() }
        let maxVal = max(values.max() ?? 1, 1)
        let stepX  = size.width / CGFloat(values.count - 1)

        return Path { p in
            let startY = size.height - CGFloat(values[0] / maxVal) * size.height
            if fill {
                p.move(to: .init(x: 0, y: size.height))
                p.addLine(to: .init(x: 0, y: startY))
            } else {
                p.move(to: .init(x: 0, y: startY))
            }
            for i in 1..<values.count {
                let x = stepX * CGFloat(i)
                let y = size.height - CGFloat(values[i] / maxVal) * size.height
                p.addLine(to: .init(x: x, y: y))
            }
            if fill {
                p.addLine(to: .init(x: stepX * CGFloat(values.count - 1), y: size.height))
                p.closeSubpath()
            }
        }
    }

    private func legendDot(color: Color, label: String) -> some View {
        HStack(spacing: 4) {
            RoundedRectangle(cornerRadius: 1).fill(color).frame(width: 12, height: 2)
            Text(label).font(.caption2).foregroundStyle(.secondary)
        }
    }
}
