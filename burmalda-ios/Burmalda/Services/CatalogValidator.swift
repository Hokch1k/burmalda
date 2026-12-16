import Foundation

enum CatalogValidationError: LocalizedError {
    case emptyCatalog
    case tooManySounds
    case duplicateID(String)
    case emptyTitle(String)
    case unsafeFileName(String)
    case badChecksum(String)

    var errorDescription: String? {
        switch self {
        case .emptyCatalog:
            return "Каталог пришёл пустым"
        case .tooManySounds:
            return "В каталоге слишком много звуков"
        case .duplicateID(let id):
            return "Повторяющийся идентификатор: \(id)"
        case .emptyTitle(let id):
            return "У звука \(id) нет названия"
        case .unsafeFileName(let file):
            return "Недопустимое имя файла: \(file)"
        case .badChecksum(let id):
            return "Некорректная контрольная сумма у \(id)"
        }
    }
}

enum CatalogValidator {
    private static let supportedExtensions = ["mp3", "m4a", "wav", "aac", "caf"]

    static func validate(_ catalog: SoundCatalog) throws {
        guard !catalog.sounds.isEmpty else {
            throw CatalogValidationError.emptyCatalog
        }

        guard catalog.sounds.count <= 500 else {
            throw CatalogValidationError.tooManySounds
        }

        var identifiers = Set<String>()

        for sound in catalog.sounds {
            guard identifiers.insert(sound.id).inserted else {
                throw CatalogValidationError.duplicateID(sound.id)
            }

            guard !sound.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw CatalogValidationError.emptyTitle(sound.id)
            }

            guard isSafeFileName(sound.file) else {
                throw CatalogValidationError.unsafeFileName(sound.file)
            }

            if let checksum = sound.checksum, !checksum.isEmpty {
                let lowercased = checksum.lowercased()
                guard lowercased.count == 64, lowercased.allSatisfy({ $0.isHexDigit }) else {
                    throw CatalogValidationError.badChecksum(sound.id)
                }
            }
        }
    }

    static func isSafeFileName(_ name: String) -> Bool {
        guard !name.isEmpty, name.count <= 120 else { return false }
        guard name == (name as NSString).lastPathComponent else { return false }
        guard !name.contains(".."), !name.contains("/"), !name.contains("\\") else { return false }

        let fileExtension = (name as NSString).pathExtension.lowercased()
        return supportedExtensions.contains(fileExtension)
    }
}
