import SwiftUI
import MakoCore

struct EqualizerView: View {
    @ObservedObject var vm: MakoViewModel

    var body: some View {
        VStack(spacing: 16) {
            // 1. Hardware EQ Preset Selector + Reset
            RazerCard {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        RazerSectionHeader("10 段硬件 DSP 均衡器", subtitle: "实时写入音箱内置 DSP（31Hz – 16kHz，±12 dB）", icon: "slider.vertical.3")
                        Button("归零重置") {
                            vm.resetEQFlat()
                        }
                        .buttonStyle(RazerPillButtonStyle(isActive: false))
                    }

                    HStack(spacing: 8) {
                        ForEach(MakoEQPreset.allCases) { preset in
                            Button {
                                vm.setEQPreset(preset)
                            } label: {
                                Text(preset.displayName)
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(RazerPillButtonStyle(isActive: vm.snapshot.eqPreset == preset))
                        }
                    }

                    // Glowing Frequency Response Curve Preview
                    eqCurveCanvas
                        .frame(height: 112)
                        .padding(.top, 4)

                    // 10-Band Interactive Vertical Sliders
                    HStack(spacing: 6) {
                        ForEach(0..<10, id: \.self) { idx in
                            let val = idx < vm.snapshot.eqBands.count ? vm.snapshot.eqBands[idx] : 0
                            VStack(spacing: 6) {
                                Text(val > 0 ? "+\(val)" : "\(val)")
                                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                    .foregroundStyle(val == 0 ? .secondary : RazerTheme.acidGreen)
                                    .frame(height: 16)

                                VerticalEQSlider(
                                    value: Binding(
                                        get: { Double(idx < vm.snapshot.eqBands.count ? vm.snapshot.eqBands[idx] : 0) },
                                        set: { vm.updateEQBand(index: idx, value: Int(round($0))) }
                                    ),
                                    range: -12...12
                                )
                                .frame(height: 130)

                                Text(MakoEQCurveTemplate.frequencyLabels[idx])
                                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(.white.opacity(0.72))
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                    .padding(.vertical, 6)
                }
            }

            // 2. Curated Razer eSports & Acoustic Templates
            RazerCard {
                VStack(alignment: .leading, spacing: 12) {
                    RazerSectionHeader("电竞与声学调音模板", subtitle: "一键写入硬件 Custom 槽位（含雷蛇官方电竞曲线）", icon: "waveform.path.ecg")

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                        ForEach(MakoEQCurveTemplate.builtInTemplates) { tpl in
                            let isCurrent = vm.snapshot.eqBands == tpl.bands
                            Button {
                                vm.applyEQTemplate(tpl)
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(tpl.name)
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundStyle(isCurrent ? Color.black : .white)
                                    Text(tpl.subtitle)
                                        .font(.system(size: 10))
                                        .foregroundStyle(isCurrent ? Color.black.opacity(0.75) : .secondary)
                                        .lineLimit(1)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(10)
                                .background(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(isCurrent ? RazerTheme.acidGreen : RazerTheme.bgCardElevated)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                .strokeBorder(isCurrent ? RazerTheme.acidGreen : Color.white.opacity(0.08), lineWidth: 1)
                                        )
                                )
                            }
                            .buttonStyle(.plain)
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
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.black.opacity(0.35))
                    .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color.white.opacity(0.06), lineWidth: 1))

                // Grid lines (+12, 0, -12 dB)
                Path { p in
                    for frac in [0.15, 0.5, 0.85] {
                        let y = h * frac
                        p.move(to: CGPoint(x: 0, y: y))
                        p.addLine(to: CGPoint(x: w, y: y))
                    }
                }
                .stroke(Color.white.opacity(0.07), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))

                // Smooth area fill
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
                .fill(RazerTheme.acidGreen.opacity(0.16))

                // Glowing curve line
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
                .stroke(RazerTheme.acidGreen, style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
                .shadow(color: RazerTheme.acidGreen.opacity(0.75), radius: 6)

                // Control nodes
                ForEach(0..<points.count, id: \.self) { i in
                    Circle()
                        .fill(RazerTheme.acidGreen)
                        .frame(width: 6, height: 6)
                        .position(points[i])
                }
            }
        }
    }
}

private struct VerticalEQSlider: View {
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
                // Track
                Capsule()
                    .fill(Color.white.opacity(0.10))
                    .frame(width: 5)

                // Active bar from center 0dB to knob
                Capsule()
                    .fill(RazerTheme.acidGreen)
                    .frame(width: 5, height: abs(knobY - midY))
                    .position(x: geo.size.width * 0.5, y: (knobY + midY) * 0.5)
                    .shadow(color: RazerTheme.acidGreen.opacity(0.6), radius: 4)

                // Thumb
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(Color.white)
                    .frame(width: 18, height: 10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .strokeBorder(RazerTheme.acidGreen, lineWidth: 1.5)
                    )
                    .shadow(color: RazerTheme.acidGreen.opacity(0.65), radius: 5)
                    .position(x: geo.size.width * 0.5, y: knobY)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { drag in
                        let clampedY = max(0, min(h, drag.location.y))
                        let ratio = 1.0 - (clampedY / h)
                        let newVal = range.lowerBound + ratio * span
                        value = round(newVal)
                    }
            )
        }
    }
}
