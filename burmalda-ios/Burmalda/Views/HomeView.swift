import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var store: SoundStore
    @EnvironmentObject private var player: SoundPlayer
    @Binding var showSettings: Bool

    @State private var searchText = ""
    @State private var selectedCategory: SoundCategory = .all
    @State private var appeared = false
    @State private var diceRotation = 0.0

    @FocusState private var searchFocused: Bool
    @Namespace private var chipNamespace

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var columns: [GridItem] {
        let minimumWidth: CGFloat = horizontalSizeClass == .regular ? 188 : 152
        return [
            GridItem(
                .adaptive(minimum: minimumWidth, maximum: 260),
                spacing: 14,
                alignment: .top
            )
        ]
    }

    private var chips: [SoundCategory] {
        [.all] + store.categories + [.favorites]
    }

    private var trimmedQuery: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var visibleSounds: [SoundItem] {
        let query = trimmedQuery

        return store.sounds.filter { sound in
            let matchesCategory: Bool

            switch selectedCategory {
            case .all:
                matchesCategory = true
            case .favorites:
                matchesCategory = store.isFavorite(sound.id)
            default:
                matchesCategory = sound.categoryKind == selectedCategory
            }

            guard matchesCategory else { return false }
            guard !query.isEmpty else { return true }

            let haystack = [
                sound.title,
                sound.subtitle ?? "",
                sound.categoryKind.title
            ].joined(separator: " ")

            return haystack.localizedStandardContains(query)
        }
    }

    private var sectionTitle: String {
        if !trimmedQuery.isEmpty { return "Результаты" }
        return selectedCategory.sectionTitle
    }

    private var statusColor: Color {
        switch store.syncPhase {
        case .syncing, .failed:
            return Theme.orange
        case .offline:
            return Theme.muted
        case .success, .idle:
            return Theme.lime
        }
    }

    private var randomHint: String {
        let count = visibleSounds.isEmpty ? store.sounds.count : visibleSounds.count
        guard count > 0 else { return "Пока пусто" }
        return "Из \(count) \(SoundStore.soundWord(count))"
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                header

                titleBlock
                    .padding(.top, 28)

                searchField
                    .padding(.top, 22)

                categoryPicker
                    .padding(.top, 14)

                randomCard
                    .padding(.top, 18)

                sectionHeader
                    .padding(.top, 28)

                if visibleSounds.isEmpty {
                    emptyState
                        .padding(.top, 14)
                } else {
                    soundGrid
                        .padding(.top, 14)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, player.currentSound == nil ? 36 : 124)
        }
        .scrollDismissesKeyboard(.interactively)
        .onAppear {
            if !appeared {
                appeared = true
            }
        }
        .onChange(of: store.categories) { newCategories in
            let isBase = selectedCategory == .all || selectedCategory == .favorites
            if !isBase && !newCategories.contains(selectedCategory) {
                withAnimation(.easeInOut(duration: 0.2)) {
                    selectedCategory = .all
                }
            }
        }
    }

    // MARK: - Шапка

    private var header: some View {
        HStack(spacing: 12) {
            HStack(spacing: 11) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Theme.lime, Theme.limeDeep],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )

                    Text("B")
                        .font(Theme.displayBold(22))
                        .foregroundStyle(Theme.ink)
                        .offset(y: -1)
                }
                .frame(width: 42, height: 42)
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Color.white.opacity(0.25), lineWidth: 1)
                )
                .shadow(color: Theme.lime.opacity(0.28), radius: 14, y: 6)

                VStack(alignment: .leading, spacing: 3) {
                    Text("burmalda")
                        .font(Theme.displayBold(18))
                        .tracking(-0.4)
                        .foregroundStyle(Theme.cream)

                    HStack(spacing: 5) {
                        PulsingDot(color: statusColor, isPulsing: store.syncPhase.isSyncing)

                        Text(store.statusLine)
                            .font(Theme.medium(11))
                            .foregroundStyle(Theme.muted)
                            .lineLimit(1)
                            .contentTransition(.opacity)
                    }
                }
            }

            Spacer(minLength: 8)

            Button {
                searchFocused = false
                showSettings = true
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Theme.cream)
                    .frame(width: 46, height: 46)
                    .background(Circle().fill(Color.white.opacity(0.07)))
                    .overlay(Circle().stroke(Color.white.opacity(0.12), lineWidth: 1))
            }
            .buttonStyle(SpringPressStyle(scale: 0.9))
            .accessibilityLabel("Настройки и обновления")
        }
    }

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: -5) {
            Text("Звуковая")
                .font(Theme.display(37))
                .tracking(-1.1)
                .foregroundStyle(Theme.cream)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            Text("шкатулка")
                .font(Theme.display(37))
                .tracking(-1.1)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .foregroundStyle(
                    LinearGradient(
                        colors: [Theme.lime, Color(hex: "#FFCE4F"), Color(hex: "#FF9E5E")],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )

            Text("Жми на карточку — и настроение звучит.")
                .font(Theme.medium(14))
                .foregroundStyle(Theme.muted)
                .lineSpacing(3)
                .padding(.top, 16)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Поиск и фильтры

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(searchFocused ? Theme.lime : Theme.muted)

            ZStack(alignment: .leading) {
                if searchText.isEmpty {
                    Text("Найти звук")
                        .font(Theme.medium(15))
                        .foregroundStyle(Theme.muted.opacity(0.72))
                }

                TextField("", text: $searchText)
                    .font(Theme.medium(15))
                    .foregroundStyle(Theme.cream)
                    .tint(Theme.lime)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
                    .focused($searchFocused)
                    .submitLabel(.search)
            }

            if !searchText.isEmpty {
                Button {
                    searchText = ""
                    UISelectionFeedbackGenerator().selectionChanged()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 17))
                        .foregroundStyle(Theme.muted.opacity(0.85))
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Очистить поиск")
                .transition(.scale.combined(with: .opacity))
            }
        }
        .padding(.horizontal, 15)
        .frame(height: 50)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white.opacity(0.06))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(
                    searchFocused ? Theme.lime.opacity(0.55) : Color.white.opacity(0.1),
                    lineWidth: 1
                )
        )
        .shadow(
            color: searchFocused ? Theme.lime.opacity(0.12) : Color.black.opacity(0.08),
            radius: 16,
            y: 6
        )
        .animation(.easeOut(duration: 0.2), value: searchFocused)
        .animation(.easeOut(duration: 0.18), value: searchText.isEmpty)
    }

    private var categoryPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(chips) { category in
                    chipView(category)
                }
            }
            .padding(.vertical, 2)
            .padding(.trailing, 4)
        }
    }

    private func chipView(_ category: SoundCategory) -> some View {
        let isSelected = category == selectedCategory

        return Button {
            guard selectedCategory != category else { return }
            UISelectionFeedbackGenerator().selectionChanged()
            withAnimation(.spring(response: 0.36, dampingFraction: 0.82)) {
                selectedCategory = category
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: category.icon)
                    .font(.system(size: 10.5, weight: .bold))

                Text(category.title)
                    .font(Theme.semibold(12.5))
                    .lineLimit(1)
            }
            .foregroundStyle(isSelected ? Theme.ink : Theme.cream.opacity(0.78))
            .padding(.horizontal, 14)
            .frame(height: 37)
            .background {
                if isSelected {
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [Theme.lime, Theme.limeDeep],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .matchedGeometryEffect(id: "selectedChip", in: chipNamespace)
                        .shadow(color: Theme.lime.opacity(0.24), radius: 12, y: 5)
                } else {
                    Capsule()
                        .fill(Color.white.opacity(0.055))
                        .overlay(Capsule().stroke(Color.white.opacity(0.09), lineWidth: 1))
                }
            }
        }
        .buttonStyle(SpringPressStyle(scale: 0.94))
    }

    // MARK: - Рулетка

    private var randomCard: some View {
        Button {
            playRandom()
        } label: {
            ZStack(alignment: .trailing) {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("РУЛЕТКА")
                            .font(Theme.extraBold(10))
                            .tracking(1.8)
                            .foregroundStyle(Theme.ink.opacity(0.55))

                        Text("Случайный звук")
                            .font(Theme.extraBold(21))
                            .foregroundStyle(Theme.ink)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)

                        Text(randomHint)
                            .font(Theme.medium(12))
                            .foregroundStyle(Theme.ink.opacity(0.6))
                            .lineLimit(1)
                    }

                    Spacer(minLength: 58)
                }

                ZStack {
                    Circle()
                        .fill(Theme.ink.opacity(0.93))
                        .frame(width: 54, height: 54)

                    Circle()
                        .stroke(Color.white.opacity(0.16), lineWidth: 1)
                        .frame(width: 54, height: 54)

                    Image(systemName: "dice.fill")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(Theme.lime)
                        .rotationEffect(.degrees(diceRotation))
                }
                .shadow(color: .black.opacity(0.30), radius: 12, y: 6)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 15)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Theme.lime, Color(hex: "#FFD35A")],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )

                    Circle()
                        .fill(Color.white.opacity(0.28))
                        .frame(width: 150, height: 150)
                        .blur(radius: 26)
                        .offset(x: 115, y: -52)

                    Circle()
                        .fill(Theme.orange.opacity(0.26))
                        .frame(width: 160, height: 160)
                        .blur(radius: 34)
                        .offset(x: -135, y: 62)
                }
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [Color.white.opacity(0.48), Color.white.opacity(0.08)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(color: Theme.lime.opacity(0.18), radius: 24, y: 12)
        }
        .buttonStyle(SpringPressStyle(scale: 0.975))
        .accessibilityLabel("Случайный звук")
        .accessibilityHint("Включить случайный звук из коллекции")
    }

    // MARK: - Сетка звуков

    private var sectionHeader: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text(sectionTitle)
                    .font(Theme.extraBold(21))
                    .foregroundStyle(Theme.cream)

                if !trimmedQuery.isEmpty {
                    Text("по запросу «\(trimmedQuery)»")
                        .font(Theme.medium(11.5))
                        .foregroundStyle(Theme.muted)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 8)

            Text("\(visibleSounds.count)")
                .font(Theme.bold(12))
                .monospacedDigit()
                .foregroundStyle(Theme.cream.opacity(0.82))
                .padding(.horizontal, 11)
                .frame(height: 26)
                .background(Capsule().fill(Color.white.opacity(0.07)))
                .overlay(Capsule().stroke(Color.white.opacity(0.08), lineWidth: 1))
        }
        .animation(.easeOut(duration: 0.2), value: sectionTitle)
    }

    private var soundGrid: some View {
        LazyVGrid(columns: columns, spacing: 14) {
            ForEach(Array(visibleSounds.enumerated()), id: \.element.id) { index, sound in
                let isCurrent = player.currentSound?.id == sound.id
                let isPlaying = isCurrent && player.isPlaying

                SoundCard(
                    sound: sound,
                    isFavorite: store.isFavorite(sound.id),
                    isCurrent: isCurrent,
                    isPlaying: isPlaying,
                    onPlay: { play(sound) },
                    onFavorite: {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            store.toggleFavorite(sound.id)
                        }
                    }
                )
                .opacity(appeared ? 1 : 0)
                .offset(y: (appeared || reduceMotion) ? 0 : 18)
                .animation(
                    reduceMotion
                        ? .easeOut(duration: 0.2)
                        : .spring(response: 0.55, dampingFraction: 0.86)
                            .delay(min(Double(index) * 0.028, 0.30)),
                    value: appeared
                )
            }
        }
    }

    // MARK: - Пустое состояние

    private var emptyIcon: String {
        if !trimmedQuery.isEmpty { return "magnifyingglass" }
        if selectedCategory == .favorites { return "heart.slash" }
        return "waveform.slash"
    }

    private var emptyTitle: String {
        if !trimmedQuery.isEmpty { return "Ничего не нашлось" }
        if selectedCategory == .favorites { return "Пока без фаворитов" }
        return "Здесь пока тихо"
    }

    private var emptyText: String {
        if !trimmedQuery.isEmpty {
            return "Попробуй другое слово или сбрось фильтр — вдруг нужный звук просто спрятался."
        }
        if selectedCategory == .favorites {
            return "Нажми на сердечко на карточке звука — он появится здесь и будет всегда под рукой."
        }
        return "Проверь обновления в настройках: новые звуки подгрузятся, когда появится интернет."
    }

    private var canResetFilters: Bool {
        !trimmedQuery.isEmpty || selectedCategory != .all
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.055))
                    .frame(width: 72, height: 72)

                Circle()
                    .stroke(Theme.lime.opacity(0.18), lineWidth: 1)
                    .frame(width: 72, height: 72)

                Image(systemName: emptyIcon)
                    .font(.system(size: 25, weight: .semibold))
                    .foregroundStyle(Theme.lime.opacity(0.92))
            }

            Text(emptyTitle)
                .font(Theme.extraBold(19))
                .foregroundStyle(Theme.cream)
                .multilineTextAlignment(.center)

            Text(emptyText)
                .font(Theme.medium(13))
                .foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)

            if canResetFilters {
                Button {
                    resetFilters()
                } label: {
                    Text("Показать все звуки")
                        .font(Theme.bold(13))
                        .foregroundStyle(Theme.ink)
                        .padding(.horizontal, 18)
                        .frame(height: 40)
                        .background(
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [Theme.lime, Theme.limeDeep],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                        )
                }
                .buttonStyle(SpringPressStyle(scale: 0.94))
                .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 30)
        .padding(.horizontal, 20)
        .background(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(Color.white.opacity(0.035))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(Color.white.opacity(0.07), lineWidth: 1)
        )
    }

    // MARK: - Действия

    private func play(_ sound: SoundItem) {
        guard let url = store.localURL(for: sound) else {
            store.requestMissingAsset(for: sound)
            return
        }

        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        searchFocused = false
        player.play(sound, url: url)
    }

    private func playRandom() {
        let basePool = visibleSounds.isEmpty ? store.sounds : visibleSounds
        guard !basePool.isEmpty else { return }

        var pool = basePool
        if pool.count > 1, let currentID = player.currentSound?.id {
            let withoutCurrent = pool.filter { $0.id != currentID }
            if !withoutCurrent.isEmpty {
                pool = withoutCurrent
            }
        }

        guard let sound = pool.randomElement() else { return }

        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        withAnimation(.spring(response: 0.6, dampingFraction: 0.55)) {
            diceRotation += 360
        }
        play(sound)
    }

    private func resetFilters() {
        UISelectionFeedbackGenerator().selectionChanged()
        withAnimation(.spring(response: 0.4, dampingFraction: 0.86)) {
            searchText = ""
            selectedCategory = .all
            searchFocused = false
        }
    }
}
