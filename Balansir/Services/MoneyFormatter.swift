import Foundation

/// Форматирование денег (§1 «Формат денег», задача 15). Разделители и положение символа —
/// из `MoneyFormat` (формат чисел из Настроек), символ — валюты приложения, сокращения
/// «млн / M / Mio.» — из языка интерфейса. Копейки показываются везде, где они есть
/// (решение владельца 2026-11-21): «84 320 ₽», «84 320,50 ₽».
enum MoneyFormatter {
    private static let minus = "\u{2212}"

    /// Узкий символ валюты приложения: «₽» и в en, а не «RUB».
    static func symbol(_ format: MoneyFormat) -> String { format.currencySymbol }

    /// Абсолютное значение суммы с символом. Знак (−/+) добавляет вызывающий код.
    static func format(_ amount: Decimal, using format: MoneyFormat) -> String {
        attachSymbol(to: number(abs(amount), using: format), using: format)
    }

    /// Баланс счёта со знаком: отрицательный — с «−» (U+2212), положительный — без «+».
    static func balance(_ amount: Decimal, using format: MoneyFormat) -> String {
        (amount < 0 ? minus : "") + self.format(amount, using: format)
    }

    /// Долг со знаком (§4.11): «+500 ₽» — вам должны, «−177 219 ₽» — вы должны, «0 ₽» — без знака.
    static func debt(_ amount: Decimal, using format: MoneyFormat) -> String {
        sign(of: amount) + self.format(amount, using: format)
    }

    /// Долг со знаком в компактном формате — для карусели (как `compact`, но и с «+»).
    static func compactDebt(_ amount: Decimal, using format: MoneyFormat) -> String {
        sign(of: amount) + compact(abs(amount), using: format)
    }

    /// Компактный формат для карусели счетов (§1): до 999 999,99 — как `format` (с копейками);
    /// от 1 млн — сокращение языка с 1 знаком («1,2 млн ₽», «₽1.2M», «1,2 Mio. ₽»). Минус — U+2212.
    static func compact(_ amount: Decimal, using format: MoneyFormat) -> String {
        let sign = amount < 0 ? minus : ""
        let absAmount = abs(amount)
        guard absAmount >= 1_000_000 else { return sign + self.format(absAmount, using: format) }
        // Слово сокращения — из языка, дробный разделитель — из выбранного формата.
        let base = Locale(identifier: format.locale.identifier)
        var short = absAmount.formatted(
            .number.notation(.compactName).precision(.fractionLength(0...1)).grouping(.never).locale(base)
        )
        if let baseSeparator = base.decimalSeparator, baseSeparator != format.decimalSeparator {
            short = short.replacingOccurrences(of: baseSeparator, with: format.decimalSeparator)
        }
        return sign + attachSymbol(to: short, using: format)
    }

    /// Число без символа: «84 320», «84 320,50». Дробная часть — только если она есть,
    /// и тогда полностью по валюте (2 знака у ₽: «,50», не «,5»).
    static func number(_ amount: Decimal, using format: MoneyFormat) -> String {
        let digits = format.fractionDigits
        var source = abs(amount)
        var rounded = Decimal()
        NSDecimalRound(&rounded, &source, digits, .plain)
        // stringValue не зависит от локали: всегда «.» и без группировки.
        let plain = NSDecimalNumber(decimal: rounded).stringValue
        let parts = plain.split(separator: ".", maxSplits: 1, omittingEmptySubsequences: false)
        var result = group(String(parts[0]), separator: format.groupingSeparator)
        if parts.count > 1, digits > 0 {
            let fraction = String(parts[1]).padding(toLength: digits, withPad: "0", startingAt: 0)
            result += format.decimalSeparator + fraction
        }
        return result
    }

    /// Группы по 3 цифры справа: «1234567» → «1 234 567».
    static func group(_ digits: String, separator: String) -> String {
        var groups: [Substring] = []
        var end = digits.endIndex
        while end > digits.startIndex {
            let start = digits.index(end, offsetBy: -3, limitedBy: digits.startIndex) ?? digits.startIndex
            groups.insert(digits[start..<end], at: 0)
            end = start
        }
        return groups.isEmpty ? digits : groups.joined(separator: separator)
    }

    private static func attachSymbol(to number: String, using format: MoneyFormat) -> String {
        let symbol = symbol(format)
        switch format.symbolPlacement {
        case .before: return symbol + number
        case .beforeSpaced: return symbol + MoneyFormat.nbsp + number
        case .after: return number + MoneyFormat.nbsp + symbol
        }
    }

    private static func sign(of amount: Decimal) -> String {
        if amount > 0 { return "+" }
        if amount < 0 { return minus }
        return ""
    }
}
