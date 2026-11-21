import SwiftUI

/// Ключи `@AppStorage` для экрана Настроек (§4.8) — в одном месте, чтобы не опечататься.
enum AppSettingsKey {
    static let appearance = "appearance"
    static let statsPeriod = "statsPeriod"
    static let statsChartKind = "statsChartKind"
    static let statsWeekStart = "statsWeekStart"
    static let eveningReminder = "eveningReminder"
    static let faceID = "faceID"
    /// Онбординг (§4.9) пройден или пропущен. `false` — показать при запуске (или сразу — из Настроек).
    static let hasSeenOnboarding = "hasSeenOnboarding"
    /// Формат чисел и валюта приложения (задача 15) — читает и пишет `MoneyFormatSettings`.
    static let numberFormat = "numberFormat"
    static let currencyCode = "currencyCode"
}

/// Тема приложения: применяется сразу через `.preferredColorScheme` в `BalansirApp`.
enum AppearanceMode: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: Self { self }

    var title: String {
        switch self {
        case .system: String(localized: "System")
        case .light: String(localized: "Light")
        case .dark: String(localized: "Dark")
        }
    }

    /// `nil` — как в системе.
    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

// MARK: - Настройки статистики (пока заглушки: значение сохраняется, но экран Статистики его не читает)

enum StatsPeriod: String, CaseIterable, Identifiable {
    case week, month, year
    var id: Self { self }

    var title: String {
        switch self {
        case .week: String(localized: "Week")
        case .month: String(localized: "Month")
        case .year: String(localized: "Year")
        }
    }
}

enum StatsChartKind: String, CaseIterable, Identifiable {
    case bars, line, pie
    var id: Self { self }

    var title: String {
        switch self {
        case .bars: String(localized: "Bars")
        case .line: String(localized: "Line")
        case .pie: String(localized: "Pie")
        }
    }
}

enum WeekStart: String, CaseIterable, Identifiable {
    case monday, sunday
    var id: Self { self }

    var title: String {
        switch self {
        case .monday: String(localized: "Monday")
        case .sunday: String(localized: "Sunday")
        }
    }
}
