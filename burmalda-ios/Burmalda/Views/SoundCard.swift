import SwiftUI

struct SoundCard: View {
    let sound: SoundItem
    let isFavorite: Bool
    let isCurrent: Bool
    let isPlaying: Bool
    let onPlay: () -> Void
    let onFavorite: () -> Void

    @Environment(\.appTheme) private var theme

    private var colorA: Color { Color(hex: sound.firstColorHex) }
    private var colorB: Color { Color(hex: sound.secondColorHex) }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Button(action: onPlay) {
                VStack(alignment: .leading, spacing: 0) {
                    emojiBadge

                    Spacer(minLength: 10)

                    Text(sound.title)
                        .font(Theme.bold(16))
                        .foregroundStyle(Theme.cream)
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)

                    if let subtitle = sound.subtitle, !subtitle.isEmpty {
                        Text(subtitle)
                            .font(Theme.medium(11.5))
                            .foregroundStyle(Theme.cream.opacity(0.54))
                            .lineLimit(1)
                            .padding(.top, 3)
                    }

                    Spacer(minLength: 8)
                    bottomRow
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .frame(height: 170, alignment: .topLeading)
                .background(cardBackground)
                .overlay(cardBorder)
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                .shadow(
                    color: colorA.opacity(isPlaying ? 0.34 : (isCurrent ? 0.22 : 0.10)),
                    radius: isPlaying ? 24 : (isCurrent ? 17 : 12),
                    x: 0,
                    y: 10
                )
            }
            .buttonStyle(SpringPressStyle(scale: 0.965))
            .accessibilityLabel("\(sound.title), \(sound.subtitle ?? sound.categoryKind.title), \(sound.durationLabel)")
            .accessibilityHint("Воспроизвести звук")

            Button(action: onFavorite) {
                Image(systemName: isFavorite ? "heart.fill" : "heart")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(isFavorite ? theme.pink : Theme.cream.opacity(0.6))
                    .frame(width: 32, height: 32)
                    .background(Circle().fill(Color.black.opacity(0.20)))
                    .overlay(
                        Circle().stroke(
                            Color.white.opacity(isFavorite ? 0.18 : 0.08),
                            lineWidth: 1
                        )
                    )
                    .shadow(
                        color: isFavorite ? theme.pink.opacity(0.35) : .clear,
                        radius: 8
                    )
            }
            .buttonStyle(SpringPressStyle(scale: 0.86))
            .padding(.top, 10)
            .padding(.trailing, 10)
            .accessibilityLabel(isFavorite ? "Убрать из избранного" : "Добавить в избранное")
        }
    }

    private var emojiBadge: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [colorA.opacity(0.34), colorB.opacity(0.16)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [colorA.opacity(0.62), Color.white.opacity(0.08)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )

            Text(sound.emoji)
                .font(.system(size: 24))
        }
        .frame(width: 48, height: 48)
    }

    @ViewBuilder
    private var bottomRow: some View {
        if isCurrent {
            HStack(spacing: 5) {
                if isPlaying {
                    EqualizerBars(barCount: 4)
                } else {
                    Image(systemName: "pause.fill")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(theme.accent)
                        .frame(width: 16, height: 12)
                }

                Text(isPlaying ? "ИГРАЕТ" : "ПАУЗА")
                    .font(Theme.extraBold(8.5))
                    .tracking(0.9)
                    .foregroundStyle(theme.accent)

                Spacer(minLength: 0)

                Text(sound.durationLabel)
                    .font(Theme.semibold(10))
                    .monospacedDigit()
                    .foregroundStyle(Theme.cream.opacity(0.62))
            }
        } else {
            HStack(spacing: 4) {
                Text(sound.categoryKind.title.uppercased())
                    .font(Theme.extraBold(8.5))
                    .tracking(0.8)
                    .foregroundStyle(colorA.opacity(0.95))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)

                Spacer(minLength: 4)

                Text(sound.durationLabel)
                    .font(Theme.semibold(10))
                    .monospacedDigit()
                    .foregroundStyle(Theme.cream.opacity(0.48))
            }
        }
    }

    private var cardBackground: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(.ultraThinMaterial)

            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            colorA.opacity(isCurrent ? 0.30 : 0.17),
                            colorB.opacity(0.07),
                            Color.white.opacity(0.025)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.12), Color.clear],
                        startPoint: .topLeading,
                        endPoint: .center
                    )
                )
        }
    }

    private var cardBorder: some View {
        RoundedRectangle(cornerRadius: 26, style: .continuous)
            .stroke(
                LinearGradient(
                    colors: [
                        Color.white.opacity(isCurrent ? 0.5 : 0.16),
                        theme.accent.opacity(isCurrent ? 0.62 : 0.12),
                        Color.white.opacity(0.04)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                lineWidth: isCurrent ? 1.4 : 1
            )
    }
}
