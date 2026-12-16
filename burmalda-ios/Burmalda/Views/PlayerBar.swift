import SwiftUI

struct PlayerBar: View {
    @EnvironmentObject private var player: SoundPlayer
    let sound: SoundItem

    private var colorA: Color { Color(hex: sound.firstColorHex) }
    private var colorB: Color { Color(hex: sound.secondColorHex) }

    private var isFinished: Bool {
        player.progress >= 0.999 && !player.isPlaying
    }

    private var stateText: String {
        if player.isPlaying { return "Играет сейчас" }
        if isFinished { return "Ещё раз?" }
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
                                colors: [colorA, colorB],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(2, geometry.size.width * CGFloat(player.progress)))
                }
            }
            .frame(height: 3)

            HStack(spacing: 11) {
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
                        .font(.system(size: 23))
                }
                .frame(width: 44, height: 44)
                .shadow(color: colorA.opacity(0.32), radius: 10, y: 4)

                VStack(alignment: .leading, spacing: 3) {
                    Text(sound.title)
                        .font(Theme.bold(14.5))
                        .foregroundStyle(Theme.cream)
                        .lineLimit(1)

                    HStack(spacing: 6) {
                        if player.isPlaying {
                            EqualizerBars(color: Theme.lime, barCount: 4)
                        }

                        Text(stateText)
                            .font(Theme.semibold(10.5))
                            .foregroundStyle(player.isPlaying ? Theme.lime : Theme.muted)
                            .lineLimit(1)

                        Text(timeText)
                            .font(Theme.medium(10.5))
                            .monospacedDigit()
                            .foregroundStyle(Theme.muted.opacity(0.8))
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 4)

                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    player.replay()
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Theme.cream.opacity(0.92))
                        .frame(width: 38, height: 38)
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
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Theme.ink)
                        .frame(width: 44, height: 44)
                        .background(
                            Circle().fill(
                                LinearGradient(
                                    colors: [Theme.lime, Theme.limeDeep],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                        )
                        .shadow(color: Theme.lime.opacity(0.28), radius: 12, y: 5)
                }
                .buttonStyle(SpringPressStyle(scale: 0.9))
                .accessibilityLabel(player.isPlaying ? "Пауза" : "Продолжить")
            }
        }
        .padding(.horizontal, 13)
        .padding(.top, 12)
        .padding(.bottom, 12)
        .background(playerBackground)
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.24),
                            colorA.opacity(0.24),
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
                        colors: [colorA.opacity(0.14), Color.clear, colorB.opacity(0.08)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        }
    }

    private var timeText: String {
        "\(Self.format(player.elapsed)) / \(Self.format(player.totalDuration))"
    }

    static func format(_ time: TimeInterval) -> String {
        guard time.isFinite, time >= 0 else { return "0:00" }
        let seconds = Int(time.rounded())
        return String(format: "%d:%02d", seconds / 60, seconds % 60)
    }
}
