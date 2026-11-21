import Testing
import Foundation
@testable import Balansir

/// Деньги: формат чисел, валюта приложения, копейки везде (задачи 10, 15).
/// Пробелы нормализуются: формат ставит неразрывные.
@Suite("MoneyFormatter")
@MainActor
struct MoneyFormatterTests {

    private func format(_ amount: Decimal, _ locale: Locale, currency: String = "RUB",
                        option: NumberFormatOption = .system) -> String {
        MoneyFormatter.format(amount, using: .test(locale, currency: currency, option: option)).normalizedSpaces
    }

    private func compact(_ amount: Decimal, _ locale: Locale, option: NumberFormatOption = .system) -> String {
        MoneyFormatter.compact(amount, using: .test(locale, option: option)).normalizedSpaces
    }

    // MARK: - ru_RU, «как в системе»

    @Test func ru_целая_сумма_без_дробной_части() {
        #expect(format(84320, TestLocale.ru) == "84 320 ₽")
        #expect(format(50, TestLocale.ru) == "50 ₽")
    }

    @Test func ru_копейки_везде_и_всегда_два_знака() {
        #expect(format(Decimal(string: "49.99")!, TestLocale.ru) == "49,99 ₽")
        #expect(format(Decimal(string: "84320.5")!, TestLocale.ru) == "84 320,50 ₽")
        #expect(format(Decimal(string: "1234567.05")!, TestLocale.ru) == "1 234 567,05 ₽")
    }

    @Test func ru_округление_до_копеек() {
        #expect(format(Decimal(string: "10.005")!, TestLocale.ru) == "10,01 ₽")
        #expect(format(Decimal(string: "10.004")!, TestLocale.ru) == "10 ₽")
    }

    @Test func ru_ровно_100_и_нуль() {
        #expect(format(100, TestLocale.ru) == "100 ₽")
        #expect(format(0, TestLocale.ru) == "0 ₽")
    }

    @Test func ru_отрицательная_сумма_форматируется_как_абсолютная() {
        #expect(format(-2400, TestLocale.ru) == "2 400 ₽")
    }

    @Test func ru_валюта_usd() {
        #expect(format(1000, TestLocale.ru, currency: "USD") == "1 000 $")
    }

    @Test func ru_compact_до_миллиона_как_обычный_с_копейками() {
        #expect(compact(999_999, TestLocale.ru) == "999 999 ₽")
        #expect(compact(Decimal(string: "154320.5")!, TestLocale.ru) == "154 320,50 ₽")
    }

    @Test func ru_compact_миллионы_и_миллиарды() {
        #expect(compact(1_000_000, TestLocale.ru) == "1 млн ₽")
        #expect(compact(1_240_000, TestLocale.ru) == "1,2 млн ₽")
        #expect(compact(2_000_000_000, TestLocale.ru) == "2 млрд ₽")
    }

    @Test func ru_compact_отрицательные_с_минусом_U2212() {
        #expect(compact(-18_400, TestLocale.ru) == "\u{2212}18 400 ₽")
        #expect(compact(-1_500_000, TestLocale.ru) == "\u{2212}1,5 млн ₽")
    }

    @Test func ru_balance_со_знаком_только_для_отрицательных() {
        let ru = MoneyFormat.test(TestLocale.ru)
        #expect(MoneyFormatter.balance(2400, using: ru).normalizedSpaces == "2 400 ₽")
        #expect(MoneyFormatter.balance(Decimal(string: "-2400.3")!, using: ru).normalizedSpaces == "\u{2212}2 400,30 ₽")
        #expect(MoneyFormatter.balance(0, using: ru).normalizedSpaces == "0 ₽")
    }

    // MARK: - en_US, «как в системе»

    @Test func en_символ_перед_суммой_запятая_для_тысяч() {
        #expect(format(84320, TestLocale.en) == "₽84,320")
        #expect(format(1000, TestLocale.en, currency: "USD") == "$1,000")
    }

    @Test func en_копейки_через_точку() {
        #expect(format(Decimal(string: "49.9")!, TestLocale.en) == "₽49.90")
    }

    @Test func en_compact() {
        #expect(compact(1_240_000, TestLocale.en) == "₽1.2M")
        #expect(compact(2_000_000_000, TestLocale.en) == "₽2B")
    }

    // MARK: - de_DE, «как в системе»

    @Test func de_точка_для_тысяч_символ_после_суммы() {
        #expect(format(84320, TestLocale.de) == "84.320 ₽")
        #expect(format(1000, TestLocale.de, currency: "EUR") == "1.000 €")
    }

    @Test func de_копейки_через_запятую() {
        #expect(format(Decimal(string: "49.99")!, TestLocale.de) == "49,99 ₽")
    }

    @Test func de_compact() {
        #expect(compact(1_240_000, TestLocale.de) == "1,2 Mio. ₽")
    }

    // MARK: - Формат чисел из Настроек важнее локали (задача 15)

    @Test func пресеты_формата_чисел() {
        let amount = Decimal(string: "1234.56")!
        #expect(format(amount, TestLocale.en, option: .spaceComma) == "1 234,56 ₽")
        #expect(format(amount, TestLocale.ru, option: .commaDot) == "₽1,234.56")
        #expect(format(amount, TestLocale.en, option: .dotComma) == "1.234,56 ₽")
        #expect(format(amount, TestLocale.ru, option: .apostropheDot) == "₽ 1’234.56")
    }

    @Test func compact_слово_из_языка_разделитель_из_формата() {
        #expect(compact(1_240_000, TestLocale.en, option: .spaceComma) == "1,2M ₽")
        #expect(compact(1_240_000, TestLocale.ru, option: .commaDot) == "₽1.2 млн")
    }

    @Test func регион_США_с_российским_форматом_чисел() {
        // Случай владельца: язык и регион — en_US, формат чисел выбран «1 234,56».
        #expect(format(Decimal(string: "100063.5")!, TestLocale.en, option: .spaceComma) == "100 063,50 ₽")
    }

    // MARK: - Валюта приложения

    @Test func символ_узкий_и_в_английском() {
        #expect(MoneyFormatter.symbol(.test(TestLocale.en)) == "₽")
        #expect(MoneyFormatter.symbol(.test(TestLocale.ru, currency: "EUR")) == "€")
    }

    @Test func знаки_после_запятой_по_валюте() {
        #expect(format(Decimal(string: "1234.5")!, TestLocale.en, currency: "JPY") == "¥1,235")
    }
}
