import CryptoKit
import Foundation

struct CatalogFetch {
    let catalog: SoundCatalog
    let baseURL: URL
}

enum CatalogServiceError: LocalizedError {
    case unavailable
    case badResponse
    case http(Int)
    case catalogTooLarge
    case invalidAudio
    case checksumMismatch

    var errorDescription: String? {
        switch self {
        case .unavailable:
            return "Сервер обновлений недоступен"
        case .badResponse:
            return "Сервер вернул неожиданный ответ"
        case .http(let code):
            return "Ошибка сервера: \(code)"
        case .catalogTooLarge:
            return "Файл каталога слишком большой"
        case .invalidAudio:
            return "Скачанный звук повреждён"
        case .checksumMismatch:
            return "Контрольная сумма звука не совпала"
        }
    }
}

final class CatalogService {
    private let session: URLSession

    init() {
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 18
        configuration.timeoutIntervalForResource = 90
        configuration.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        configuration.urlCache = nil
        configuration.waitsForConnectivity = false
        session = URLSession(configuration: configuration)
    }

    func fetchCatalog(from urls: [URL]) async throws -> CatalogFetch {
        var lastError: Error?

        for url in urls {
            do {
                let requestURL = Self.cacheBusted(url)
                var request = URLRequest(
                    url: requestURL,
                    cachePolicy: .reloadIgnoringLocalAndRemoteCacheData,
                    timeoutInterval: 18
                )
                request.setValue("no-cache", forHTTPHeaderField: "Cache-Control")
                request.setValue("Burmalda/1.0 (iOS)", forHTTPHeaderField: "User-Agent")

                let (data, response) = try await session.data(for: request)
                guard let http = response as? HTTPURLResponse else {
                    throw CatalogServiceError.badResponse
                }
                guard (200...299).contains(http.statusCode) else {
                    throw CatalogServiceError.http(http.statusCode)
                }
                guard data.count <= 2_000_000 else {
                    throw CatalogServiceError.catalogTooLarge
                }

                let catalog = try JSONDecoder().decode(SoundCatalog.self, from: data)
                try CatalogValidator.validate(catalog)
                return CatalogFetch(catalog: catalog, baseURL: url)
            } catch {
                lastError = error
            }
        }

        throw lastError ?? CatalogServiceError.unavailable
    }

    func downloadSound(at url: URL, expectedChecksum: String?) async throws -> Data {
        var request = URLRequest(
            url: url,
            cachePolicy: .reloadIgnoringLocalAndRemoteCacheData,
            timeoutInterval: 35
        )
        request.setValue("no-cache", forHTTPHeaderField: "Cache-Control")
        request.setValue("Burmalda/1.0 (iOS)", forHTTPHeaderField: "User-Agent")

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw CatalogServiceError.badResponse
        }
        guard (200...299).contains(http.statusCode) else {
            throw CatalogServiceError.http(http.statusCode)
        }
        guard data.count >= 512, data.count <= 25_000_000 else {
            throw CatalogServiceError.invalidAudio
        }

        if let expectedChecksum, !expectedChecksum.isEmpty {
            let actual = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
            guard actual == expectedChecksum.lowercased() else {
                throw CatalogServiceError.checksumMismatch
            }
        }

        return data
    }

    private static func cacheBusted(_ url: URL) -> URL {
        guard var components = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
            return url
        }

        var items = components.queryItems ?? []
        items.append(URLQueryItem(name: "_", value: String(Int(Date().timeIntervalSince1970))))
        components.queryItems = items
        return components.url ?? url
    }
}
