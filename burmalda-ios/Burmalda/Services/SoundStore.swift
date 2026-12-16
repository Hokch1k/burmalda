import Combine
import CryptoKit
import Foundation
import Network
import UIKit

@MainActor
final class SoundStore: ObservableObject {
    enum SyncPhase: Equatable {
        case idle
        case syncing(String)
        case success(Date)
        case offline
        case failed(String)

        var isSyncing: Bool {
            if case .syncing = self { return true }
            return false
        }

        var isOffline: Bool {
            if case .offline = self { return true }
            return false
        }
    }

    static let remoteCatalogURLs: [URL] = [
        URL(string: "https://raw.githubusercontent.com/Hokch1k/burmalda-sounds/main/catalog.json")!,
        URL(string: "https://cdn.jsdelivr.net/gh/Hokch1k/burmalda-sounds@main/catalog.json")!
    ]

    @Published private(set) var sounds: [SoundItem] = []
    @Published private(set) var categories: [SoundCategory] = []
    @Published private(set) var favoriteIDs: Set<String> = []
    @Published private(set) var syncPhase: SyncPhase = .idle
    @Published private(set) var lastSuccessfulSync: Date?
    @Published private(set) var isOnline = true
    @Published private(set) var catalogVersion = 0
    @Published var toastMessage: String?

    @Published var autoUpdate: Bool {
        didSet {
            guard oldValue != autoUpdate else { return }
            defaults.set(autoUpdate, forKey: Keys.autoUpdate)
            if autoUpdate {
                Task { await performSync(force: false) }
            }
        }
    }

    private enum Keys {
        static let autoUpdate = "burmalda.autoUpdate"
        static let favorites = "burmalda.favorites"
        static let lastSync = "burmalda.lastSync"
    }

    private let defaults = UserDefaults.standard
    private let service = CatalogService()
    private let fileManager = FileManager.default
    private let cacheDirectory: URL
    private let cachedCatalogURL: URL
    private let cachedSoundsDirectory: URL

    private var cachedCatalog: SoundCatalog?
    private var isSyncing = false
    private var lastSyncAttempt: Date?
    private var initialLoadDone = false
    private var pathMonitor: NWPathMonitor?
    private let monitorQueue = DispatchQueue(label: "com.burmalda.network.monitor")
    private var toastTask: Task<Void, Never>?

    init() {
        let manager = FileManager.default
        let base = manager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? manager.temporaryDirectory
        cacheDirectory = base.appendingPathComponent("Burmalda", isDirectory: true)
        cachedCatalogURL = cacheDirectory.appendingPathComponent("catalog.json", isDirectory: false)
        cachedSoundsDirectory = cacheDirectory.appendingPathComponent("sounds", isDirectory: true)

        autoUpdate = (defaults.object(forKey: Keys.autoUpdate) as? Bool) ?? true
        lastSuccessfulSync = defaults.object(forKey: Keys.lastSync) as? Date

        if let saved = defaults.array(forKey: Keys.favorites) as? [String] {
            favoriteIDs = Set(saved)
        }

        try? manager.createDirectory(at: cachedSoundsDirectory, withIntermediateDirectories: true)

        loadInitialCatalog()
        startNetworkMonitor()
    }

    // MARK: - Публичный интерфейс

    var statusLine: String {
        let countText = "\(sounds.count) \(Self.soundWord(sounds.count))"

        switch syncPhase {
        case .syncing:
            return "Обновляем каталог…"
        case .offline:
            return "\(countText) · офлайн"
        case .failed:
            return "\(countText) · нет связи"
        case .success:
            return "\(countText) · актуально"
        case .idle:
            return countText
        }
    }

    func localURL(for sound: SoundItem) -> URL? {
        let expected = normalizedChecksum(sound.checksum)
        let cached = cachedSoundsDirectory.appendingPathComponent(sound.file, isDirectory: false)
        if fileManager.fileExists(atPath: cached.path), isValid(cached, expected: expected) {
            return cached
        }
        if let bundled = bundledURL(for: sound), isValid(bundled, expected: expected) {
            return bundled
        }
        return nil
    }

    func isFavorite(_ id: String) -> Bool {
        favoriteIDs.contains(id)
    }

    func toggleFavorite(_ id: String) {
        if favoriteIDs.contains(id) {
            favoriteIDs.remove(id)
        } else {
            favoriteIDs.insert(id)
        }
        defaults.set(Array(favoriteIDs).sorted(), forKey: Keys.favorites)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    func syncNow() async {
        await performSync(force: true)
    }

    func handleForeground() {
        guard autoUpdate else { return }
        Task { await performSync(force: false) }
    }

    func requestMissingAsset(for sound: SoundItem) {
        showToast("«\(sound.title)» ещё не загружен")
        Task { await performSync(force: true) }
    }

    func resetDownloadedSounds() {
        guard !isSyncing else { return }

        try? fileManager.removeItem(at: cachedCatalogURL)
        try? fileManager.removeItem(at: cachedSoundsDirectory)
        try? fileManager.createDirectory(at: cachedSoundsDirectory, withIntermediateDirectories: true)

        lastSuccessfulSync = nil
        defaults.removeObject(forKey: Keys.lastSync)
        syncPhase = .idle

        guard let bundled = readCatalog(at: bundledCatalogURL()) else { return }
        cachedCatalog = bundled
        catalogVersion = bundled.version
        applyCatalog(bundled)
        showToast("Загруженные обновления удалены")
    }

    // MARK: - Первичная загрузка и офлайн-режим

    private func loadInitialCatalog() {
        var loaded = false

        if let cached = readCatalog(at: cachedCatalogURL) {
            cachedCatalog = cached
            catalogVersion = cached.version
            applyCatalog(cached)
            loaded = !sounds.isEmpty
        }

        if !loaded, let bundled = readCatalog(at: bundledCatalogURL()) {
            cachedCatalog = bundled
            catalogVersion = bundled.version
            applyCatalog(bundled)
        }

        rebuildCategories()
    }

    private func applyCatalog(_ catalog: SoundCatalog) {
        sounds = catalog.sounds.filter { localURL(for: $0) != nil }
        favoriteIDs.formIntersection(Set(catalog.sounds.map(\.id)))
        rebuildCategories()
    }

    private func readCatalog(at url: URL?) -> SoundCatalog? {
        guard let url,
              let data = try? Data(contentsOf: url),
              let catalog = try? JSONDecoder().decode(SoundCatalog.self, from: data) else {
            return nil
        }

        do {
            try CatalogValidator.validate(catalog)
            return catalog
        } catch {
            return nil
        }
    }

    private func bundledCatalogURL() -> URL? {
        if let url = Bundle.main.url(forResource: "catalog", withExtension: "json") {
            return url
        }

        for directory in ["Catalog", "Resources/Catalog", "burmalda-catalog"] {
            if let url = Bundle.main.url(
                forResource: "catalog",
                withExtension: "json",
                subdirectory: directory
            ) {
                return url
            }
        }

        return nil
    }

    private func bundledURL(for sound: SoundItem) -> URL? {
        let source = sound.file as NSString
        let name = source.deletingPathExtension
        let fileExtension = source.pathExtension

        if let url = Bundle.main.url(forResource: name, withExtension: fileExtension) {
            return url
        }

        for directory in ["Sounds", "sounds", "Resources/Sounds", "burmalda-catalog/sounds"] {
            if let url = Bundle.main.url(
                forResource: name,
                withExtension: fileExtension,
                subdirectory: directory
            ) {
                return url
            }
        }

        return nil
    }

    private func rebuildCategories() {
        let present = Set(sounds.map(\.categoryKind))
        let ordered: [SoundCategory] = [.memes, .mellstroy, .effects, .music, .other]
        categories = ordered.filter { present.contains($0) }
    }

    // MARK: - Синхронизация

    private func performSync(force: Bool) async {
        guard !isSyncing else { return }

        if !force, let lastAttempt = lastSyncAttempt, Date().timeIntervalSince(lastAttempt) < 90 {
            return
        }

        isSyncing = true
        lastSyncAttempt = Date()
        let previousIDs = Set(sounds.map(\.id))
        let previousVersion = cachedCatalog?.version

        syncPhase = .syncing("Проверяем обновления…")
        defer { isSyncing = false }

        do {
            let fetch = try await service.fetchCatalog(from: Self.remoteCatalogURLs)
            let catalog = fetch.catalog
            var availableIDs = Set<String>()
            var failedTitles: [String] = []

            for sound in catalog.sounds {
                if needsDownload(for: sound) {
                    syncPhase = .syncing("Скачиваем «\(sound.title)»…")
                }

                do {
                    _ = try await prepare(sound, relativeTo: fetch.baseURL)
                    availableIDs.insert(sound.id)
                } catch {
                    if localURL(for: sound) != nil {
                        availableIDs.insert(sound.id)
                    } else if !failedTitles.contains(sound.title) {
                        failedTitles.append(sound.title)
                    }
                }
            }

            try saveCatalog(catalog)
            cachedCatalog = catalog
            catalogVersion = catalog.version

            let available = catalog.sounds.filter { availableIDs.contains($0.id) }
            sounds = available
            favoriteIDs.formIntersection(Set(catalog.sounds.map(\.id)))
            defaults.set(Array(favoriteIDs).sorted(), forKey: Keys.favorites)
            rebuildCategories()
            cleanupCache(keeping: Set(catalog.sounds.map(\.file)))

            let now = Date()
            lastSuccessfulSync = now
            defaults.set(now, forKey: Keys.lastSync)

            if failedTitles.isEmpty {
                syncPhase = .success(now)
            } else {
                let names = failedTitles.prefix(2).joined(separator: ", ")
                syncPhase = .failed("Не удалось скачать: \(names)")
            }

            let addedCount = available.filter { !previousIDs.contains($0.id) }.count
            let removedCount = previousIDs.subtracting(Set(available.map(\.id))).count
            let versionChanged = previousVersion != catalog.version

            if addedCount > 0 {
                let word = addedCount == 1 ? "Новый звук" : "Новых звуков"
                showToast("\(word): \(addedCount) — уже в коллекции")
            } else if removedCount > 0 {
                showToast("Коллекция обновлена")
            } else if versionChanged && initialLoadDone {
                showToast("Каталог обновлён")
            }

            initialLoadDone = true
        } catch {
            if isOfflineError(error) || !isOnline {
                syncPhase = .offline
            } else {
                syncPhase = .failed(error.localizedDescription)
            }
        }
    }

    /// Возвращает локальный URL, при необходимости скачивая файл в кэш.
    private func prepare(_ sound: SoundItem, relativeTo catalogURL: URL) async throws -> URL {
        let expected = normalizedChecksum(sound.checksum)
        let cached = cachedSoundsDirectory.appendingPathComponent(sound.file, isDirectory: false)

        if fileManager.fileExists(atPath: cached.path) {
            if isValid(cached, expected: expected) {
                return cached
            }
            if let bundled = bundledURL(for: sound), isValid(bundled, expected: expected) {
                // Битый кэш убираем, чтобы приложение снова играло встроенную версию.
                try? fileManager.removeItem(at: cached)
                return bundled
            }
        }

        if let bundled = bundledURL(for: sound), isValid(bundled, expected: expected) {
            return bundled
        }

        let base = catalogURL.deletingLastPathComponent()
        let remoteURL = base
            .appendingPathComponent("sounds", isDirectory: true)
            .appendingPathComponent(sound.file, isDirectory: false)

        let data = try await service.downloadSound(at: remoteURL, expectedChecksum: expected)

        try fileManager.createDirectory(at: cachedSoundsDirectory, withIntermediateDirectories: true)
        let temporary = cachedSoundsDirectory.appendingPathComponent(".\(UUID().uuidString).part")
        try data.write(to: temporary, options: .atomic)

        if fileManager.fileExists(atPath: cached.path) {
            try fileManager.removeItem(at: cached)
        }
        try fileManager.moveItem(at: temporary, to: cached)
        return cached
    }

    private func needsDownload(for sound: SoundItem) -> Bool {
        let expected = normalizedChecksum(sound.checksum)
        let cached = cachedSoundsDirectory.appendingPathComponent(sound.file, isDirectory: false)

        if fileManager.fileExists(atPath: cached.path), isValid(cached, expected: expected) {
            return false
        }

        if let bundled = bundledURL(for: sound), isValid(bundled, expected: expected) {
            return false
        }

        return true
    }

    private func saveCatalog(_ catalog: SoundCatalog) throws {
        try fileManager.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
        let data = try JSONEncoder().encode(catalog)
        try data.write(to: cachedCatalogURL, options: .atomic)
    }

    private func cleanupCache(keeping fileNames: Set<String>) {
        guard let files = try? fileManager.contentsOfDirectory(
            at: cachedSoundsDirectory,
            includingPropertiesForKeys: nil
        ) else {
            return
        }

        for file in files where !fileNames.contains(file.lastPathComponent) {
            try? fileManager.removeItem(at: file)
        }
    }

    private func normalizedChecksum(_ checksum: String?) -> String? {
        guard let value = checksum else { return nil }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return trimmed.isEmpty ? nil : trimmed
    }

    private func isValid(_ url: URL, expected: String?) -> Bool {
        guard let expected = expected else { return true }
        return sha256(of: url) == expected
    }

    private func sha256(of url: URL) -> String? {
        guard let data = try? Data(contentsOf: url, options: .mappedIfSafe) else {
            return nil
        }
        return sha256(of: data)
    }

    private func sha256(of data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    private func isOfflineError(_ error: Error) -> Bool {
        guard let urlError = error as? URLError else { return false }
        return [
            .notConnectedToInternet,
            .networkConnectionLost,
            .dataNotAllowed,
            .cannotFindHost,
            .cannotConnectToHost,
            .internationalRoamingOff
        ].contains(urlError.code)
    }

    // MARK: - Сеть

    private func startNetworkMonitor() {
        let monitor = NWPathMonitor()
        monitor.pathUpdateHandler = { [weak self] path in
            let online = path.status == .satisfied
            Task { @MainActor [weak self] in
                self?.networkChanged(online: online)
            }
        }
        monitor.start(queue: monitorQueue)
        pathMonitor = monitor
    }

    private func networkChanged(online: Bool) {
        isOnline = online

        if online {
            if syncPhase.isOffline {
                syncPhase = .idle
            }
            if autoUpdate {
                Task { await performSync(force: true) }
            }
        } else if !isSyncing {
            syncPhase = .offline
        }
    }

    // MARK: - Вспомогательное

    private func showToast(_ message: String) {
        toastTask?.cancel()
        toastMessage = message
        toastTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 3_400_000_000)
            guard !Task.isCancelled else { return }
            self?.toastMessage = nil
        }
    }

    static func soundWord(_ count: Int) -> String {
        let mod10 = count % 10
        let mod100 = count % 100

        if mod10 == 1 && mod100 != 11 {
            return "звук"
        }
        if (2...4).contains(mod10) && !(12...14).contains(mod100) {
            return "звука"
        }
        return "звуков"
    }
}
