import Combine
import SwiftUI

/// Палитры оформления Burmalda. Звуковые карточки сохраняют свои цвета, а фон,
/// акценты, кнопки и плеер следуют выбранной теме.
enum AppTheme: String, CaseIterable, Identifiable {
    case neon
    case sunset
    case cyber
    case matrix
    case bubblegum

    var id: String { rawValue }

    var title: String {
        switch self {
        case .neon: return "Неон"
        case .sunset: return "Закат"
        case .cyber: return "Кибер"
        case .matrix: return "Матрица"
        case .bubblegum: return "Баблгам"
        }
    }

    var subtitle: String {
        switch self {
        case .neon: return "Лайм и ночной город"
        case .sunset: return "Тёплый персиковый закат"
        case .cyber: return "Ледяной неон"
        case .matrix: return "Цифровая зелень"
        case .bubblegum: return "Розовая жвачка"
        }
    }

    var accent: Color { Color(hex: palette.accent) }
    var accentDeep: Color { Color(hex: palette.accentDeep) }
    var accentMid: Color { Color(hex: palette.accentMid) }
    var accentHot: Color { Color(hex: palette.accentHot) }

    var orange: Color { Color(hex: palette.orange) }
    var pink: Color { Color(hex: palette.pink) }
    var violet: Color { Color(hex: palette.violet) }
    var cyan: Color { Color(hex: palette.cyan) }

    var backgroundTop: Color { Color(hex: palette.backgroundTop) }
    var backgroundMid: Color { Color(hex: palette.backgroundMid) }
    var backgroundBottom: Color { Color(hex: palette.backgroundBottom) }

    /// Единый предупреждающий цвет для ошибок, офлайна и сброса.
    var warning: Color { Color(hex: "#FF9F43") }

    /// Градиент основных кнопок и логотипа.
    var accentGradient: [Color] { [accent, accentDeep] }

    /// Градиент заголовка «шкатулка».
    var titleGradient: [Color] { [accent, accentMid, accentHot] }

    /// Градиент карточки рулетки.
    var rouletteGradient: [Color] { [accent, accentMid] }

    /// Цвета мини-превью в выборе темы.
    var previewGradient: [Color] {
        [Color(hex: palette.previewA), Color(hex: palette.previewB)]
    }

    private var palette: (
        accent: String,
        accentDeep: String,
        accentMid: String,
        accentHot: String,
        orange: String,
        pink: String,
        violet: String,
        cyan: String,
        backgroundTop: String,
        backgroundMid: String,
        backgroundBottom: String,
        previewA: String,
        previewB: String
    ) {
        switch self {
        case .neon:
            return (
                accent: "#D9FF63",
                accentDeep: "#B6EE38",
                accentMid: "#FFCE4F",
                accentHot: "#FF9E5E",
                orange: "#FF8A3D",
                pink: "#FF3D8B",
                violet: "#8B5CF6",
                cyan: "#42E8E0",
                backgroundTop: "#171026",
                backgroundMid: "#09060F",
                backgroundBottom: "#06040A",
                previewA: "#D9FF63",
                previewB: "#FF8A3D"
            )
        case .sunset:
            return (
                accent: "#FFB84D",
                accentDeep: "#FF7A3D",
                accentMid: "#FFD36E",
                accentHot: "#FF5E7A",
                orange: "#FF6B4A",
                pink: "#FF4D8D",
                violet: "#B14BFF",
                cyan: "#FF9A6B",
                backgroundTop: "#2B1220",
                backgroundMid: "#120810",
                backgroundBottom: "#0B050B",
                previewA: "#FFB84D",
                previewB: "#FF4D8D"
            )
        case .cyber:
            return (
                accent: "#5EF2FF",
                accentDeep: "#2BC8FF",
                accentMid: "#7AA7FF",
                accentHot: "#C06BFF",
                orange: "#6C7BFF",
                pink: "#FF4FD8",
                violet: "#6D5DFF",
                cyan: "#00E5FF",
                backgroundTop: "#0A1838",
                backgroundMid: "#050A1C",
                backgroundBottom: "#03050F",
                previewA: "#5EF2FF",
                previewB: "#7A6BFF"
            )
        case .matrix:
            return (
                accent: "#8CFF7A",
                accentDeep: "#22E58B",
                accentMid: "#D4FF6B",
                accentHot: "#35F0B0",
                orange: "#1FCB8A",
                pink: "#66FFB2",
                violet: "#137A57",
                cyan: "#8CFFE0",
                backgroundTop: "#08251A",
                backgroundMid: "#04110C",
                backgroundBottom: "#020806",
                previewA: "#8CFF7A",
                previewB: "#22E58B"
            )
        case .bubblegum:
            return (
                accent: "#FF9ADC",
                accentDeep: "#FF62BE",
                accentMid: "#FFC7F0",
                accentHot: "#C79BFF",
                orange: "#FF9EBB",
                pink: "#FF4FA3",
                violet: "#A66BFF",
                cyan: "#7DD3FC",
                backgroundTop: "#2C1035",
                backgroundMid: "#130817",
                backgroundBottom: "#0A050D",
                previewA: "#FF9ADC",
                previewB: "#A66BFF"
            )
        }
    }
}

@MainActor
final class ThemeManager: ObservableObject {
    @Published var selected: AppTheme {
        didSet {
            guard oldValue != selected else { return }
            UserDefaults.standard.set(selected.rawValue, forKey: Self.storageKey)
        }
    }

    private static let storageKey = "burmalda.theme"

    init() {
        let saved = UserDefaults.standard.string(forKey: Self.storageKey) ?? ""
        selected = AppTheme(rawValue: saved) ?? .neon
    }

    var theme: AppTheme { selected }

    func select(_ theme: AppTheme) {
        guard selected != theme else { return }
        selected = theme
    }
}

private struct AppThemeKey: EnvironmentKey {
    static let defaultValue: AppTheme = .neon
}

extension EnvironmentValues {
    var appTheme: AppTheme {
        get { self[AppThemeKey.self] }
        set { self[AppThemeKey.self] = newValue }
    }
}
