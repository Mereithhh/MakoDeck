import SwiftUI
import MakoCore

struct EqualizerView: View {
    var vm: MakoViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: UI.Space.lg) {
            // 1. 10-Band Hardware DSP EQ
            ShadcnCard {
                VStack(alignment: .leading, spacing: UI.Space.lg) {
                    ShadcnCardHeader(
                        "10 段硬件 DSP 均衡器",
                        description: "实时写入音箱内置 DSP（31Hz – 16kHz，±12 dB）"
                    ) {
                        Button("归零重置") {
                            vm.resetEQFlat()
                        }
                        .buttonStyle(ShadcnButtonStyle(variant: .outline, size: .sm))
                    }

                    ShadcnTabs(
                        tabs: MakoEQPreset.allCases,
                        selection: Binding(
                            get: { vm.snapshot.eqPreset },
                            set: { vm.setEQPreset($0) }
                        ),
                        title: { $0.displayName }
                    )

                    eqCurveCanvas
                        .frame(height: 112)

                    HStack(spacing: 6) {
                        ForEach(0..<10, id: \.self) { idx in
                            let val = idx < vm.snapshot.eqBands.count ? vm.snapshot.eqBands[idx] : 0
                            VStack(spacing: 6) {
                                Text(val > 0 ? "+\(val)" : "\(val)")
                                    .font(UI.FontToken.monoSmall)
                                    .foregroundStyle(val == 0 ? UI.ColorToken.subtleForeground : UI.ColorToken.primary)
                                    .frame(height: 16)

                                VerticalEQFader(
                                    value: Binding(
                                        get: { Double(idx < vm.snapshot.eqBands.count ? vm.snapshot.eqBands[idx] : 0) },
                                        set: { vm.updateEQBand(index: idx, value: Int(round($0))) }
                                    ),
                                    range: -12...12
                                )
                                .frame(height: 126)

                                Text(MakoEQCurveTemplate.frequencyLabels[idx])
                                    .font(UI.FontToken.monoSmall)
                                    .foregroundStyle(UI.ColorToken.mutedForeground)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }

            // 2. Curated Templates
            ShadcnCard {
                VStack(alignment: .leading, spacing: UI.Space.md) {
                    ShadcnCardHeader(
                        "电竞与声学调音模板",
                        description: "一键写入硬件自定义均衡器槽位"
                    )

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: UI.Space.sm), count: 4), spacing: UI.Space.sm) {
                        ForEach(MakoEQCurveTemplate.builtInTemplates) { tpl in
                            ShadcnOptionButton(
                                title: tpl.name,
                                subtitle: tpl.subtitle,
                                isSelected: vm.snapshot.eqBands == tpl.bands
                            ) {
                                vm.applyEQTemplate(tpl)
                            }
                        }
                    }
                }
            }
        }
    }

    private var eqCurveCanvas: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let bands = vm.snapshot.eqBands.count == 10 ? vm.snapshot.eqBands : Array(repeating: 0, count: 10)
            let points: [CGPoint] = bands.enumerated().map { idx, val in
                let x = w * (Double(idx) + 0.5) / 10.0
                let norm = (12.0 - Double(val)) / 24.0
                let y = 12.0 + norm * (h - 24.0)
                return CGPoint(x: x, y: y)
            }

            ZStack {
                RoundedRectangle(cornerRadius: UI.Radius.md, style: .continuous)
                    .fill(UI.ColorToken.background)
                    .overlay(
                        RoundedRectangle(cornerRadius: UI.Radius.md, style: .continuous)
                            .strokeBorder(UI.ColorToken.border, lineWidth: 1)
                    )

                Path { p in
                    for frac in [0.18, 0.5, 0.82] {
                        let y = h * frac
                        p.move(to: CGPoint(x: 0, y: y))
                        p.addLine(to: CGPoint(x: w, y: y))
                    }
                }
                .stroke(UI.ColorToken.borderSubtle, style: StrokeStyle(lineWidth: 1, dash: [4, 4]))

                Path { p in
                    guard let first = points.first, let last = points.last else { return }
                    p.move(to: CGPoint(x: first.x, y: h * 0.5))
                    p.addLine(to: first)
                    for i in 1..<points.count {
                        let prev = points[i - 1]
                        let cur = points[i]
                        let midX = (prev.x + cur.x) * 0.5
                        p.addCurve(to: cur, control1: CGPoint(x: midX, y: prev.y), control2: CGPoint(x: midX, y: cur.y))
                    }
                    p.addLine(to: CGPoint(x: last.x, y: h * 0.5))
                    p.closeSubpath()
                }
                .fill(UI.ColorToken.primary.opacity(0.12))

                Path { p in
                    guard let first = points.first else { return }
                    p.move(to: first)
                    for i in 1..<points.count {
                        let prev = points[i - 1]
                        let cur = points[i]
                        let midX = (prev.x + cur.x) * 0.5
                        p.addCurve(to: cur, control1: CGPoint(x: midX, y: prev.y), control2: CGPoint(x: midX, y: cur.y))
                    }
                }
                .stroke(UI.ColorToken.primary, style: StrokeStyle(lineWidth: 2, lineCap: .round))

                ForEach(0..<points.count, id: \.self) { i in
                    Circle()
                        .fill(UI.ColorToken.foreground)
                        .frame(width: 6, height: 6)
                        .overlay(Circle().strokeBorder(UI.ColorToken.primary, lineWidth: 1.5))
                        .position(points[i])
                }
            }
        }
    }
}

private struct VerticalEQFader: View {
    @Binding var value: Double
    let range: ClosedRange<Double>

    var body: some View {
        GeometryReader { geo in
            let h = max(1, geo.size.height)
            let span = range.upperBound - range.lowerBound
            let frac = (range.upperBound - value) / span
            let knobY = max(8, min(h - 8, frac * h))
            let midY = h * 0.5

            ZStack {
                Capsule()
                    .fill(UI.ColorToken.secondary)
                    .frame(width: 4)

                Capsule()
                    .fill(UI.ColorToken.primary)
                    .frame(width: 4, height: abs(knobY - midY))
                    .position(x: geo.size.width * 0.5, y: (knobY + midY) * 0.5)

                Circle()
                    .fill(UI.ColorToken.foreground)
                    .frame(width: 14, height: 14)
                    .overlay(Circle().strokeBorder(UI.ColorToken.primary, lineWidth: 1.5))
                    .position(x: geo.size.width * 0.5, y: knobY)
            }
            .contentShape(Rectangle())
            .pointerCursor()
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { drag in
                        let clampedY = max(0, min(h, drag.location.y))
                        let ratio = 1.0 - (clampedY / h)
                        value = round(range.lowerBound + ratio * span)
                    }
            )
        }
    }
}
