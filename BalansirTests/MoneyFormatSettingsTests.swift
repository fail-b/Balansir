import Testing
import Foundation
@testable import Balansir

/// Формат чисел и валюта приложения (задача 15): значения по умолчанию, сохранение, список валют.
@Suite("MoneyFormatSettings")
@MainActor
struct MoneyFormatSettingsTests {

    private func makeStore() -> UserDefaults {
        let name = "MoneyFormatSettingsTests.\(UUID().uuidString)"
        let store = UserDefaults(suiteName: name)!
        store.removePersistentDomain(forName: name)
        return store
    }

    @Test func по_умолчанию_формат_системы_и_валюта_региона() {
        #expect(MoneyFormatSettings(store: makeStore(), locale: TestLocale.ru).numberFormat == .system)
        #expect(MoneyFormatSettings(store: makeStore(), locale: TestLocale.ru).currencyCode == "RUB")
        #expect(MoneyFormatSettings(store: makeStore(), locale: TestLocale.en).currencyCode == "USD")
        #expect(MoneyFormatSettings(store: makeStore(), locale: TestLocale.de).currencyCode == "EUR")
    }

    @Test func выбор_сохраняется_между_запусками() {
        let store = makeStore()
        let settings = MoneyFormatSettings(store: store, locale: TestLocale.en)
        settings.numberFormat = .spaceComma
        settings.currencyCode = "KZT"
        let reopened = MoneyFormatSettings(store: store, locale: TestLocale.en)
        #expect(reopened.numberFormat == .spaceComma)
        #expect(reopened.currencyCode == "KZT")
    }

    @Test func формат_собирается_из_настроек() {
        let settings = MoneyFormatSettings.inMemory(locale: TestLocale.en, currencyCode: "EUR")
        settings.numberFormat = .dotComma
        #expect(MoneyFormatter.format(Decimal(string: "1234.5")!, using: settings.format).normalizedSpaces == "1.234,50 €")
    }

    @Test func текущая_валюта_всегда_в_списке() {
        #expect(CurrencyList.options(including: "RUB") == CurrencyList.codes)
        #expect(CurrencyList.options(including: "JPY").first == "JPY")
        #expect(MoneyFormatSettings.inMemory(locale: TestLocale.ru, currencyCode: "JPY").currencyOptions.contains("JPY"))
    }
}
