import MemoryCore
import SwiftUI

struct Trend: View {
    let points: [Point]
    let language: Language
    private let ink = LinearGradient(colors: [.cyan, .blue, .indigo], startPoint: .leading, endPoint: .trailing)

    var body: some View {
        let values = points.map(\.value)
        let peak = values.max() ?? 1
        let floor = values.min() ?? 0
        let lower = max(0, min(0.8, ((floor - 0.05) * 10).rounded(.down) / 10))
        let upper = min(1, max(lower + 0.2, ((peak + 0.05) * 10).rounded(.up) / 10))
        VStack(spacing: 5) {
            HStack(spacing: 6) {
                Canvas { context, size in
                    guard let last = points.last else { return }
                    let width = size.width - 8
                    let height = size.height - 10
                    for row in 0...2 {
                        let y = 5 + height * CGFloat(row) / 2
                        var grid = Path()
                        grid.move(to: CGPoint(x: 4, y: y))
                        grid.addLine(to: CGPoint(x: width + 4, y: y))
                        context.stroke(grid, with: .color(.secondary.opacity(0.22)),
                                       style: StrokeStyle(lineWidth: 0.7, dash: [3, 3]))
                    }
                    var stroke = Path()
                    var area = Path()
                    var startX = 0.0
                    var end = CGPoint.zero
                    var previous: TimeInterval?
                    for sample in points {
                        let x = 4 + width * (1 - (last.time - sample.time) / History.duration)
                        let y = 5 + height * (upper - sample.value) / (upper - lower)
                        let position = CGPoint(x: x, y: y)
                        if let previous, sample.time - previous <= 40 {
                            stroke.addLine(to: position)
                            area.addLine(to: position)
                        } else {
                            if previous != nil {
                                area.addLine(to: CGPoint(x: end.x, y: size.height))
                                area.addLine(to: CGPoint(x: startX, y: size.height))
                                area.closeSubpath()
                            }
                            startX = x
                            area.move(to: position)
                            stroke.move(to: position)
                        }
                        end = position
                        previous = sample.time
                    }
                    area.addLine(to: CGPoint(x: end.x, y: size.height))
                    area.addLine(to: CGPoint(x: startX, y: size.height))
                    area.closeSubpath()
                    context.fill(area, with: .linearGradient(
                        Gradient(colors: [.blue.opacity(0.26), .indigo.opacity(0.015)]),
                        startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height)))
                    context.stroke(stroke, with: .style(ink),
                                   style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                    context.fill(Path(ellipseIn: CGRect(x: end.x - 3, y: end.y - 3, width: 6, height: 6)),
                                 with: .color(.indigo))
                }
                VStack(alignment: .trailing) {
                    Text(percent(upper))
                    Spacer()
                    Text(percent(lower))
                }
                .frame(width: 31)
            }
            .frame(height: 65)
            HStack {
                Text(language("5 min ago", "5 分钟前"))
                Spacer()
                Text(language("Now", "现在"))
            }.padding(.trailing, 37)
        }
        .font(.system(size: 10, weight: .medium).monospacedDigit())
        .foregroundStyle(.secondary)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(language("Memory trend, last 5 minutes", "最近五分钟内存趋势"))
        .accessibilityValue("\(percent(floor)) – \(percent(peak))")
    }

    private func percent(_ value: Double) -> String { "\(Int((value * 100).rounded()))%" }
}
