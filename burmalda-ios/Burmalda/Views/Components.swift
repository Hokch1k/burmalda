import Foundation
import SwiftUI

struct SpringPressStyle: ButtonStyle {
    var scale: CGFloat = 0.96

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .brightness(configuration.isPressed ? 0.025 : 0)
            .animation(.spring(response: 0.28, dampingFraction: 0.72), value: configuration.isPressed)
    }
}

struct PulsingDot: View {
    let color: Color
    let isPulsing: Bool

    @State private var pulse = false

    var body: some View {
        ZStack {
            if isPulsing {
                Circle()
                    .fill(color.opacity(0.4))
                    .frame(width: 11, height: 11)
                    .scaleEffect(pulse ? 1.55 : 0.55)
                    .opacity(pulse ? 0 : 1)
            }

            Circle()
                .fill(color)
                .frame(width: 6.5, height: 6.5)
                .shadow(color: color.opacity(0.75), radius: 5)
        }
        .frame(width: 12, height: 12)
        .onAppear { updatePulse() }
        .onChange(of: isPulsing) { _ in updatePulse() }
    }

    private func updatePulse() {
        pulse = false
        guard isPulsing else { return }
        withAnimation(.easeOut(duration: 1.15).repeatForever(autoreverses: false)) {
            pulse = true
        }
    }
}

struct EqualizerBars: View {
    var color: Color? = nil
    var barCount: Int = 4

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.appTheme) private var theme

    private var barColor: Color { color ?? theme.accent }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24.0, paused: reduceMotion)) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate

            HStack(alignment: .bottom, spacing: 2) {
                ForEach(0..<barCount, id: \.self) { index in
                    let height: CGFloat = reduceMotion
                        ? CGFloat(6 + (index % 3) * 3)
                        : CGFloat(
                            4 + (0.5 + 0.5 * sin(
                                time * (5.4 + Double(index) * 1.15) + Double(index) * 1.35
                            )) * 10
                        )

                    Capsule()
                        .fill(barColor)
                        .frame(width: 2.7, height: height)
                }
            }
            .frame(height: 15, alignment: .bottom)
        }
    }
}

struct ToastView: View {
    let text: String

    @Environment(\.appTheme) private var theme

    var body: some View {
        HStack(spacing: 9) {
            Image(systemName: "sparkles")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(theme.accent)

            Text(text)
                .font(Theme.semibold(13))
                .foregroundStyle(Theme.cream)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            Capsule()
                .fill(.ultraThinMaterial)
                .overlay(Capsule().fill(Theme.ink.opacity(0.74)))
                .overlay(Capsule().stroke(theme.accent.opacity(0.3), lineWidth: 1))
        )
        .shadow(color: .black.opacity(0.36), radius: 20, y: 10)
    }
}
