import SwiftUI

/// Формат чисел и валюта приложения (задача 15): выбираются в Настройках и онбординге,
/// хранятся в UserDefaults. Один объект на приложение (создаётся в `BalansirApp`):
/// VM получают его через init, View — `MoneyFormat` через `\.moneyFormat`.
/// `@Observable`: после смены в Настройках все суммы перерисовываются сразу.
@Observable
final class MoneyFormatSettings {
    var numberFormat: NumberFormatOption {
        didSet { store?.set(numberFormat.rawValue, forKey: AppSettingsKey.numberFormat) }
    }
    /// Смена валюты меняет только символ, суммы не пересчитываются (решение владельца 2026-11-21).
    /// Поле `currency` у старых записей не трогаем: по нему считаются минимальные единицы.
    var currencyCode: String {
        didSet { store?.set(currencyCode, forKey: AppSettingsKey.currencyCode) }
    }

    /// Язык интерфейса и системный формат чисел.
    @ObservationIgnored let locale: Locale
    /// `nil` — без сохранения (тесты, превью).
    @ObservationIgnored private let store: UserDefaults?

    init(store: UserDefaults? = .standard, locale: Locale = .current) {
        self.store = store
        self.locale = locale
        numberFormat = store?.string(forKey: AppSettingsKey.numberFormat).flatMap { NumberFormatOption(rawValue: $0) } ?? .system
        currencyCode = store?.string(forKey: AppSettingsKey.currencyCode) ?? CurrencyList.defaultCode(for: locale)
    }

    /// Без сохранения, с форматом «как в системе» указанной локали — для тестов и значений по умолчанию в VM.
    static func inMemory(locale: Locale, currencyCode: String? = nil) -> MoneyFormatSettings {
        let settings = MoneyFormatSettings(store: nil, locale: locale)
        if let currencyCode { settings.currencyCode = currencyCode }
        return settings
    }

    var format: MoneyFormat {
        MoneyFormat(option: numberFormat, currencyCode: currencyCode, locale: locale)
    }

    /// Подпись варианта формата: у «Как в системе» — с образцом («Системный · 1 234,56»).
    func numberFormatTitle(_ option: NumberFormatOption) -> String {
        guard option == .system else { return option.title }
        let sample = MoneyFormatter.number(Decimal(string: "1234.56")!,
                                           using: MoneyFormat(option: .system, currencyCode: "USD", locale: locale))
        return "\(option.title) · \(sample)"
    }

    /// Варианты валюты для выбора: короткий список + текущая.
    var currencyOptions: [String] { CurrencyList.options(including: currencyCode) }

    /// «₽ · Российский рубль» — подпись валюты в выборе.
    func currencyTitle(_ code: String) -> String {
        let symbol = MoneyFormat(option: .system, currencyCode: code, locale: locale).currencySymbol
        let name = CurrencyList.name(of: code, locale: locale)
        return symbol == code ? name : "\(symbol) · \(name)"
    }
}

extension EnvironmentValues {
    /// Формат денег для View. Значение задаёт `BalansirApp` из `MoneyFormatSettings`.
    @Entry var moneyFormat = MoneyFormat(option: .system, currencyCode: CurrencyList.defaultCode(for: .current),
                                         locale: .current)
}
