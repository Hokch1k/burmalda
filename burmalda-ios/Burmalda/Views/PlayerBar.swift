import SwiftUI

struct PlayerBar: View {
    @EnvironmentObject private var player: SoundPlayer
    @Environment(\.appTheme) private var theme
    let sound: SoundItem

    private var colorA: Color { Color(hex: sound.firstColorHex) }
    private var colorB: Color { Color(hex: sound.secondColorHex) }

    private var isFinished: Bool {
        player.progress >= 0.999 && !player.isPlaying
    }

    private var stateText: String {
        if player.isPlaying {
            return player.isLooping ? "Повтор" : "Играет сейчас"
        }
        if isFinished {
            return "Ещё раз?"
        }
        return "Пауза"
    }

    var body: some View {
        VStack(spacing: 10) {
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.11))

                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: theme.accentGradient,
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(2, geometry.size.width * CGFloat(player.progress)))
                }
            }
            .frame(height: 3)

            HStack(spacing: 8) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [colorA.opacity(0.9), colorB.opacity(0.68)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )

                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Color.white.opacity(0.22), lineWidth: 1)

                    Text(sound.emoji)
                        .font(.system(size: 22))
                }
                .frame(width: 42, height: 42)
                .shadow(color: colorA.opacity(0.32), radius: 10, y: 4)

                VStack(alignment: .leading, spacing: 3) {
                    Text(sound.title)
                        .font(Theme.bold(14.5))
                        .foregroundStyle(Theme.cream)
                        .lineLimit(1)

                    HStack(spacing: 5) {
                        if player.isPlaying {
                            EqualizerBars(barCount: 4)
                        }

                        Text(stateText)
                            .font(Theme.semibold(10.5))
                            .foregroundStyle(player.isPlaying ? theme.accent : Theme.muted)
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 4)

                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    player.toggleLoop()
                } label: {
                    Image(systemName: "repeat")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(player.isLooping ? Theme.ink : Theme.cream.opacity(0.82))
                        .frame(width: 34, height: 34)
                        .background(
                            Circle().fill(
                                player.isLooping ? theme.accent : Color.white.opacity(0.07)
                            )
                        )
                        .overlay(
                            Circle().stroke(
                                player.isLooping ? theme.accent.opacity(0.5) : Color.white.opacity(0.1),
                                lineWidth: 1
                            )
                        )
                        .shadow(color: player.isLooping ? theme.accent.opacity(0.26) : .clear, radius: 9, y: 3)
                }
                .buttonStyle(SpringPressStyle(scale: 0.88))
                .accessibilityLabel(player.isLooping ? "Выключить автоповтор" : "Включить автоповтор")

                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    player.replay()
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Theme.cream.opacity(0.92))
                        .frame(width: 32, height: 32)
                        .background(Circle().fill(Color.white.opacity(0.07)))
                        .overlay(Circle().stroke(Color.white.opacity(0.1), lineWidth: 1))
                }
                .buttonStyle(SpringPressStyle(scale: 0.88))
                .accessibilityLabel("Повторить звук")

                Button {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    player.togglePause()
                } label: {
                    Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Theme.ink)
                        .frame(width: 42, height: 42)
                        .background(
                            Circle().fill(
                                LinearGradient(
                                    colors: theme.accentGradient,
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                        )
                        .shadow(color: theme.accent.opacity(0.28), radius: 12, y: 5)
                }
                .buttonStyle(SpringPressStyle(scale: 0.9))
                .accessibilityLabel(player.isPlaying ? "Пауза" : "Продолжить")
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 12)
        .padding(.bottom, 12)
        .background(playerBackground)
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.24),
                            theme.accent.opacity(0.26),
                            Color.white.opacity(0.06)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
        .shadow(color: .black.opacity(0.42), radius: 24, y: 12)
        .overlay(alignment: .topTrailing) {
            Button {
                player.dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 8.5, weight: .bold))
                    .foregroundStyle(Theme.cream.opacity(0.78))
                    .frame(width: 22, height: 22)
                    .background(Circle().fill(Theme.ink.opacity(0.92)))
                    .overlay(Circle().stroke(Color.white.opacity(0.14), lineWidth: 1))
            }
            .buttonStyle(.plain)
            .offset(x: 6, y: -6)
            .accessibilityLabel("Закрыть плеер")
        }
    }

    private var playerBackground: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(.ultraThinMaterial)

            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(Theme.ink.opacity(0.74))

            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [theme.accent.opacity(0.15), Color.clear, colorB.opacity(0.08)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        }
    }
}
