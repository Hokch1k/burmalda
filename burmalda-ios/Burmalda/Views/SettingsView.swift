import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: SoundStore
    @EnvironmentObject private var player: SoundPlayer
    @EnvironmentObject private var themeManager: ThemeManager
    @Environment(\.appTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    @State private var showResetConfirm = false

    private var statusText: String {
        switch store.syncPhase {
        case .syncing:
            return "Обновляем…"
        case .success:
            return "Актуально"
        case .offline:
            return "Офлайн-режим"
        case .failed:
            return "Ошибка сети"
        case .idle:
            return store.lastSuccessfulSync == nil ? "Готово к проверке" : "Ожидание"
        }
    }

    private var statusColor: Color {
        switch store.syncPhase {
        case .syncing, .failed:
            return theme.warning
        case .offline:
            return Theme.muted
        case .success, .idle:
            return theme.accent
        }
    }

    private var lastSyncText: String {
        guard let date = store.lastSuccessfulSync else { return "Ещё не было" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.dateFormat = Calendar.current.isDateInToday(date) ? "Сегодня, HH:mm" : "d MMMM, HH:mm"
        return formatter.string(from: date)
    }

    var body: some View {
        ZStack {
            AuroraBackgroundView()
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    topBar

                    identityBlock
                        .padding(.top, 4)

                    appearanceCard
                        .padding(.top, 4)

                    updatesCard

                    autoUpdateCard

                    playbackCard

                    syncButton

                    howItWorksCard

                    resetCard

                    footer
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 36)
            }
        }
        .preferredColorScheme(.dark)
        .alert("Сбросить загруженные звуки?", isPresented: $showResetConfirm) {
            Button("Отмена", role: .cancel) {}
            Button("Сбросить", role: .destructive) {
                store.resetDownloadedSounds()
            }
        } message: {
            Text("Скачанные обновления будут удалены. Встроенные звуки останутся, а при появлении интернета каталог снова обновится.")
        }
    }

    // MARK: - Шапка

    private var topBar: some View {
        HStack(spacing: 12) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.down")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Theme.cream)
                    .frame(width: 42, height: 42)
                    .background(Circle().fill(Color.white.opacity(0.07)))
                    .overlay(Circle().stroke(Color.white.opacity(0.12), lineWidth: 1))
            }
            .buttonStyle(SpringPressStyle(scale: 0.9))
            .accessibilityLabel("Закрыть настройки")

            Text("Настройки")
                .font(Theme.extraBold(20))
                .foregroundStyle(Theme.cream)

            Spacer(minLength: 8)

            Text("v1.1")
                .font(Theme.bold(11))
                .foregroundStyle(Theme.muted)
                .padding(.horizontal, 10)
                .frame(height: 26)
                .background(Capsule().fill(Color.white.opacity(0.06)))
                .overlay(Capsule().stroke(Color.white.opacity(0.08), lineWidth: 1))
        }
    }

    private var identityBlock: some View {
        HStack(spacing: 14) {
            Image("BrandLogo")
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .frame(width: 70, height: 70)
                .shadow(color: theme.accent.opacity(0.24), radius: 18, y: 8)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text("Burmalda")
                    .font(Theme.displayBold(21))
                    .tracking(-0.4)
                    .foregroundStyle(Theme.cream)

                Text("Твоя звуковая шкатулка. Звуки остаются с тобой даже без сети.")
                    .font(Theme.medium(12))
                    .foregroundStyle(Theme.muted)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: - Оформление

    private var appearanceCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(theme.accent.opacity(0.13))

                    Image(systemName: "paintpalette.fill")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(theme.accent)
                }
                .frame(width: 40, height: 40)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Тема оформления")
                        .font(Theme.extraBold(16))
                        .foregroundStyle(Theme.cream)

                    Text("Фон, акценты и плеер меняют настроение")
                        .font(Theme.medium(11.5))
                        .foregroundStyle(Theme.muted)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 4)

                Text(theme.title)
                    .font(Theme.bold(10.5))
                    .foregroundStyle(theme.accent)
                    .lineLimit(1)
                    .padding(.horizontal, 10)
                    .frame(height: 26)
                    .background(Capsule().fill(theme.accent.opacity(0.12)))
                    .overlay(Capsule().stroke(theme.accent.opacity(0.24), lineWidth: 1))
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 11) {
                    ForEach(AppTheme.allCases) { item in
                        themeSwatch(item, isSelected: item == themeManager.selected)
                    }
                }
                .padding(.vertical, 2)
                .padding(.trailing, 4)
            }
        }
        .padding(18)
        .background(cardBackground(cornerRadius: 28))
        .overlay(cardBorder(cornerRadius: 28))
    }

    private func themeSwatch(_ item: AppTheme, isSelected: Bool) -> some View {
        Button {
            guard item != themeManager.selected else { return }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) {
                themeManager.select(item)
            }
        } label: {
            VStack(spacing: 7) {
                ZStack {
                    LinearGradient(
                        colors: [item.backgroundTop, item.backgroundMid, item.backgroundBottom],
                        startPoint: .top,
                        endPoint: .bottom
                    )

                    Circle()
                        .fill(item.pink.opacity(0.82))
                        .frame(width: 54, height: 54)
                        .blur(radius: 13)
                        .offset(x: 22, y: -24)

                    Circle()
                        .fill(item.violet.opacity(0.9))
                        .frame(width: 58, height: 58)
                        .blur(radius: 15)
                        .offset(x: -22, y: 26)

                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: item.previewGradient,
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 38, height: 38)
                        .overlay(
                            Text("B")
                                .font(Theme.displayBold(18))
                                .foregroundStyle(Theme.ink)
                                .offset(y: -1)
                        )
                        .rotationEffect(.degrees(-6))
                        .shadow(color: .black.opacity(0.28), radius: 8, y: 4)

                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 19, weight: .bold))
                            .foregroundStyle(Theme.ink, item.accent)
                            .offset(x: 25, y: 25)
                    }
                }
                .frame(width: 86, height: 96)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(
                            isSelected ? item.accent : Color.white.opacity(0.10),
                            lineWidth: isSelected ? 2.2 : 1
                        )
                )
                .shadow(color: isSelected ? item.accent.opacity(0.26) : .clear, radius: 12, y: 5)

                Text(item.title)
                    .font(Theme.semibold(11))
                    .foregroundStyle(isSelected ? Theme.cream : Theme.muted)
                    .lineLimit(1)
            }
        }
        .buttonStyle(SpringPressStyle(scale: 0.94))
        .accessibilityLabel("Тема \(item.title)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    // MARK: - Обновления

    private var updatesCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(theme.accent.opacity(0.13))

                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(theme.accent)
                }
                .frame(width: 40, height: 40)

                Text("Обновления звуков")
                    .font(Theme.extraBold(16))
                    .foregroundStyle(Theme.cream)

                Spacer(minLength: 6)

                HStack(spacing: 6) {
                    if store.syncPhase.isSyncing {
                        ProgressView()
                            .controlSize(.mini)
                            .tint(statusColor)
                    } else {
                        Circle()
                            .fill(statusColor)
                            .frame(width: 6, height: 6)
                    }

                    Text(statusText)
                        .font(Theme.bold(10.5))
                        .foregroundStyle(statusColor)
                        .lineLimit(1)
                }
                .padding(.horizontal, 10)
                .frame(height: 26)
                .background(Capsule().fill(statusColor.opacity(0.11)))
                .overlay(Capsule().stroke(statusColor.opacity(0.22), lineWidth: 1))
            }

            Rectangle()
                .fill(Color.white.opacity(0.07))
                .frame(height: 1)

            VStack(spacing: 12) {
                infoRow(title: "Версия каталога", value: "№ \(store.catalogVersion)")
                infoRow(title: "Последняя проверка", value: lastSyncText)
                infoRow(
                    title: "Доступно звуков",
                    value: "\(store.sounds.count) \(SoundStore.soundWord(store.sounds.count))"
                )
                infoRow(
                    title: "Офлайн-режим",
                    value: store.isOnline ? "Включён" : "Активен",
                    valueColor: store.isOnline ? theme.accent : theme.warning
                )
            }
        }
        .padding(18)
        .background(cardBackground(cornerRadius: 28))
        .overlay(cardBorder(cornerRadius: 28))
    }

    private func infoRow(title: String, value: String, valueColor: Color = Theme.cream) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(title)
                .font(Theme.medium(12.5))
                .foregroundStyle(Theme.muted)

            Spacer(minLength: 8)

            Text(value)
                .font(Theme.semibold(12.5))
                .foregroundStyle(valueColor)
                .multilineTextAlignment(.trailing)
                .lineLimit(2)
        }
    }

    private var autoUpdateCard: some View {
        HStack(spacing: 13) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(theme.violet.opacity(0.18))

                Image(systemName: "bolt.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color(hex: "#C4B5FD"))
            }
            .frame(width: 40, height: 40)

            VStack(alignment: .leading, spacing: 3) {
                Text("Автообновление")
                    .font(Theme.bold(14))
                    .foregroundStyle(Theme.cream)

                Text("Проверять новые звуки при запуске и при появлении интернета.")
                    .font(Theme.medium(11.5))
                    .foregroundStyle(Theme.muted)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 6)

            Toggle("", isOn: $store.autoUpdate)
                .labelsHidden()
                .tint(theme.accent)
                .accessibilityLabel("Автообновление звуков")
        }
        .padding(16)
        .background(cardBackground(cornerRadius: 26))
        .overlay(cardBorder(cornerRadius: 26))
    }

    private var playbackCard: some View {
        HStack(spacing: 13) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(theme.accent.opacity(0.14))

                Image(systemName: "repeat")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(theme.accent)
            }
            .frame(width: 40, height: 40)

            VStack(alignment: .leading, spacing: 3) {
                Text("??????????")
                    .font(Theme.bold(14))
                    .foregroundStyle(Theme.cream)

                Text("??????????? ????, ???? ?? ?????????. ???????? ? ? ????-??????.")
                    .font(Theme.medium(11.5))
                    .foregroundStyle(Theme.muted)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 6)

            Toggle("", isOn: $player.isAutoRepeat)
                .labelsHidden()
                .tint(theme.accent)
                .accessibilityLabel("?????????? ?????")
        }
        .padding(16)
        .background(cardBackground(cornerRadius: 26))
        .overlay(cardBorder(cornerRadius: 26))
    }

    private var syncButton: some View {
        let isSyncing = store.syncPhase.isSyncing

        return Button {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            Task { await store.syncNow() }
        } label: {
            HStack(spacing: 12) {
                Group {
                    if isSyncing {
                        ProgressView()
                            .tint(Theme.ink)
                    } else {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.system(size: 17, weight: .bold))
                    }
                }
                .frame(width: 22, height: 22)

                VStack(alignment: .leading, spacing: 2) {
                    Text(isSyncing ? "Обновляем…" : "Проверить обновления")
                        .font(Theme.extraBold(15))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1)

                    Text(isSyncing ? "Скачиваем новые звуки" : "Найти свежие звуки в каталоге")
                        .font(Theme.semibold(11))
                        .foregroundStyle(Theme.ink.opacity(0.62))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }

                Spacer(minLength: 4)

                Image(systemName: store.isOnline ? "arrow.right" : "wifi.slash")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Theme.ink.opacity(0.7))
            }
            .padding(.horizontal, 18)
            .frame(maxWidth: .infinity, minHeight: 62)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [theme.accent, theme.accentDeep],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(Color.white.opacity(0.32), lineWidth: 1)
            )
            .shadow(color: theme.accent.opacity(0.22), radius: 20, y: 10)
            .opacity(isSyncing ? 0.86 : 1)
        }
        .buttonStyle(SpringPressStyle(scale: 0.975))
        .disabled(isSyncing)
    }

    // MARK: - Как это работает

    private var howItWorksCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Как это работает")
                .font(Theme.extraBold(16))
                .foregroundStyle(Theme.cream)

            stepRow(
                number: "01",
                title: "Каталог в интернете",
                text: "Приложение сверяется с catalog.json и узнаёт, какие звуки появились."
            )

            stepRow(
                number: "02",
                title: "Скачивание в память",
                text: "Новые звуки сохраняются на устройстве и потом открываются без сети."
            )

            stepRow(
                number: "03",
                title: "Офлайн навсегда",
                text: "Встроенные звуки уже внутри, а скачанные остаются до очистки."
            )
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cardBackground(cornerRadius: 28))
        .overlay(cardBorder(cornerRadius: 28))
    }

    private func stepRow(number: String, title: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(number)
                .font(Theme.extraBold(10))
                .tracking(0.6)
                .foregroundStyle(theme.accent)
                .frame(width: 34, height: 26)
                .background(Capsule().fill(theme.accent.opacity(0.11)))
                .overlay(Capsule().stroke(theme.accent.opacity(0.2), lineWidth: 1))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(Theme.bold(13))
                    .foregroundStyle(Theme.cream)

                Text(text)
                    .font(Theme.medium(11.5))
                    .foregroundStyle(Theme.muted)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: - Очистка

    private var resetCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(theme.warning.opacity(0.12))

                    Image(systemName: "trash")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(theme.warning)
                }
                .frame(width: 40, height: 40)

                VStack(alignment: .leading, spacing: 3) {
                    Text("Очистить загрузки")
                        .font(Theme.bold(14))
                        .foregroundStyle(Theme.cream)

                    Text("Удалит только скачанные обновления. Встроенные звуки останутся на месте.")
                        .font(Theme.medium(11.5))
                        .foregroundStyle(Theme.muted)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Button {
                showResetConfirm = true
            } label: {
                Text("Сбросить загруженные звуки")
                    .font(Theme.bold(13))
                    .foregroundStyle(theme.warning)
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(theme.warning.opacity(0.10)))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(theme.warning.opacity(0.26), lineWidth: 1)
                    )
            }
            .buttonStyle(SpringPressStyle(scale: 0.97))
            .disabled(store.syncPhase.isSyncing)
            .opacity(store.syncPhase.isSyncing ? 0.5 : 1)
        }
        .padding(16)
        .background(cardBackground(cornerRadius: 26))
        .overlay(cardBorder(cornerRadius: 26))
    }

    private var footer: some View {
        VStack(spacing: 5) {
            Text("Burmalda · версия 1.1")
                .font(Theme.bold(11))
                .foregroundStyle(Theme.cream.opacity(0.5))

            Text("Сделано для хорошего настроения")
                .font(Theme.medium(11))
                .foregroundStyle(Theme.muted.opacity(0.65))
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 4)
    }

    // MARK: - Стили

    private func cardBackground(cornerRadius: CGFloat) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(.ultraThinMaterial)

            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.07),
                            theme.warning.opacity(0.045),
                            Color.white.opacity(0.02)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        }
    }

    private func cardBorder(cornerRadius: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .stroke(
                LinearGradient(
                    colors: [
                        Color.white.opacity(0.22),
                        Color.white.opacity(0.07),
                        Color.white.opacity(0.035)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                lineWidth: 1
            )
    }
}
