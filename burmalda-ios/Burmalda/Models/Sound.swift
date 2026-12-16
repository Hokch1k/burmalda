import Foundation

struct SoundCatalog: Codable, Equatable {
    let version: Int
    let updatedAt: String?
    let sounds: [SoundItem]
}

struct SoundItem: Identifiable, Codable, Hashable {
    let id: String
    let title: String
    let subtitle: String?
    let file: String
    let category: String
    let emoji: String
    let colors: [String]
    let duration: Double
    let checksum: String?

    var categoryKind: SoundCategory {
        SoundCategory(rawValue: category) ?? .other
    }

    var firstColorHex: String {
        colors.first ?? "#D9FF63"
    }

    var secondColorHex: String {
        colors.dropFirst().first ?? colors.first ?? "#FF8A3D"
    }

    var durationLabel: String {
        if duration < 10 {
            let rounded = (duration * 10).rounded() / 10
            return String(format: "%.1f", rounded).replacingOccurrences(of: ".", with: ",") + " с"
        }

        let totalSeconds = Int(duration.rounded())
        return String(format: "%d:%02d", totalSeconds / 60, totalSeconds % 60)
    }
}

enum SoundCategory: String, CaseIterable, Identifiable {
    case all
    case favorites
    case memes
    case mellstroy
    case effects
    case music
    case other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: return "Все"
        case .favorites: return "Избранное"
        case .memes: return "Мемы"
        case .mellstroy: return "Mellstroy"
        case .effects: return "Эффекты"
        case .music: return "Музыка"
        case .other: return "Другое"
        }
    }

    var sectionTitle: String {
        switch self {
        case .all: return "Все звуки"
        case .favorites: return "Избранное"
        default: return title
        }
    }

    var icon: String {
        switch self {
        case .all: return "square.grid.2x2.fill"
        case .favorites: return "heart.fill"
        case .memes: return "face.smiling.inverse"
        case .mellstroy: return "bolt.fill"
        case .effects: return "waveform"
        case .music: return "music.note"
        case .other: return "shapes.fill"
        }
    }
}
