import Foundation
import SwiftUI

/// Живой фон приложения: медленно дышащие цветные пятна на глубоком тёмном градиенте.
/// Цвета берутся из активной темы оформления.
struct AuroraBackgroundView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.appTheme) private var theme

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 20.0, paused: reduceMotion)) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate

            Canvas { context, size in
                drawBase(&context, size: size)

                context.drawLayer { layer in
                    layer.addFilter(.blur(radius: max(size.width, size.height) * 0.15))

                    let pinkCenter = CGPoint(
                        x: size.width * CGFloat(0.84 + 0.08 * sin(time * 0.070)),
                        y: size.height * CGFloat(0.12 + 0.05 * cos(time * 0.090))
                    )
                    drawGlow(
                        in: &layer,
                        center: pinkCenter,
                        radius: size.width * 0.74,
                        color: theme.pink
                    )

                    let orangeCenter = CGPoint(
                        x: size.width * CGFloat(0.12 + 0.07 * cos(time * 0.060)),
                        y: size.height * CGFloat(0.30 + 0.06 * sin(time * 0.080))
                    )
                    drawGlow(
                        in: &layer,
                        center: orangeCenter,
                        radius: size.width * 0.70,
                        color: theme.orange
                    )

                    let violetCenter = CGPoint(
                        x: size.width * CGFloat(0.24 + 0.10 * sin(time * 0.050 + 1.4)),
                        y: size.height * CGFloat(0.84 + 0.05 * cos(time * 0.070 + 0.6))
                    )
                    drawGlow(
                        in: &layer,
                        center: violetCenter,
                        radius: size.width * 0.86,
                        color: theme.violet
                    )

                    let cyanCenter = CGPoint(
                        x: size.width * CGFloat(0.92 + 0.06 * cos(time * 0.080 + 2.0)),
                        y: size.height * CGFloat(0.66 + 0.06 * sin(time * 0.060 + 1.0))
                    )
                    drawGlow(
                        in: &layer,
                        center: cyanCenter,
                        radius: size.width * 0.52,
                        color: theme.cyan.opacity(0.55)
                    )
                }

                drawVignette(&context, size: size)
            }
        }
        .overlay {
            Image("NoiseTexture")
                .resizable(resizingMode: .tile)
                .opacity(0.055)
                .blendMode(.overlay)
                .allowsHitTesting(false)
        }
        .overlay {
            LinearGradient(
                colors: [Color.white.opacity(0.035), Color.clear],
                startPoint: .top,
                endPoint: .center
            )
            .allowsHitTesting(false)
        }
    }

    private func drawBase(_ context: inout GraphicsContext, size: CGSize) {
        let rect = CGRect(origin: .zero, size: size)
        let gradient = Gradient(colors: [
            theme.backgroundTop,
            theme.backgroundMid,
            theme.backgroundBottom
        ])

        context.fill(
            Path(rect),
            with: .linearGradient(
                gradient,
                startPoint: CGPoint(x: size.width * 0.1, y: 0),
                endPoint: CGPoint(x: size.width * 0.85, y: size.height)
            )
        )
    }

    private func drawGlow(
        in context: inout GraphicsContext,
        center: CGPoint,
        radius: CGFloat,
        color: Color
    ) {
        let rect = CGRect(
            x: center.x - radius,
            y: center.y - radius,
            width: radius * 2,
            height: radius * 2
        )
        let gradient = Gradient(colors: [
            color.opacity(0.62),
            color.opacity(0.26),
            color.opacity(0)
        ])

        context.fill(
            Path(ellipseIn: rect),
            with: .radialGradient(gradient, center: center, startRadius: 0, endRadius: radius)
        )
    }

    private func drawVignette(_ context: inout GraphicsContext, size: CGSize) {
        let rect = CGRect(origin: .zero, size: size)
        let center = CGPoint(x: size.width * 0.5, y: size.height * 0.42)
        let gradient = Gradient(colors: [
            Color.clear,
            Color.black.opacity(0.18),
            Color.black.opacity(0.62)
        ])

        context.fill(
            Path(rect),
            with: .radialGradient(
                gradient,
                center: center,
                startRadius: size.width * 0.22,
                endRadius: max(size.width, size.height) * 0.82
            )
        )
    }
}
