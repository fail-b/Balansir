import Foundation

/// Формат чисел из Настроек (задача 15): разделители тысяч и дробной части.
/// `system` — как в iOS («Язык и регион» → «Формат чисел», даже если он не совпадает с регионом).
nonisolated enum NumberFormatOption: String, CaseIterable, Identifiable, Sendable {
    case system
    /// «1 234,56 ₽»
    case spaceComma
    /// «₽1,234.56»
    case commaDot
    /// «1.234,56 ₽»
    case dotComma
    /// «₽ 1’234.56»
    case apostropheDot

    var id: Self { self }

    /// Подпись в Настройках: образец числа, одинаковый на всех языках. У `system` — текст.
    var title: String {
        switch self {
        case .system: String(localized: "numberFormat.system", defaultValue: "System")
        case .spaceComma: "1 234,56"
        case .commaDot: "1,234.56"
        case .dotComma: "1.234,56"
        case .apostropheDot: "1’234.56"
        }
    }
}

/// Положение символа валюты — из выбранного формата (отдельной настройки нет, решение владельца 2026-11-21).
nonisolated enum CurrencySymbolPlacement: Sendable, Equatable {
    /// «₽1,234.56»
    case before
    /// «₽ 1’234.56»
    case beforeSpaced
    /// «1 234,56 ₽»
    case after
}

/// Всё, что нужно для показа денег: разделители, положение символа, валюта приложения и язык
/// (сокращения «млн / M / Mio.» и символ валюты). Значение, без состояния — удобно в тестах.
/// `nonisolated`: нужен в значении по умолчанию `EnvironmentValues`, а таргет по умолчанию — MainActor.
nonisolated struct MoneyFormat: Equatable, Sendable {
    /// Неразрывный пробел: между числом и символом и в группах тысяч, чтобы сумма не переносилась.
    static let nbsp = "\u{00A0}"

    let decimalSeparator: String
    let groupingSeparator: String
    let symbolPlacement: CurrencySymbolPlacement
    /// ISO-код валюты приложения (одна на всё приложение).
    let currencyCode: String
    /// Язык интерфейса: сокращения больших чисел и написание символа валюты.
    let locale: Locale
    /// Узкий символ валюты приложения: «₽» и в en, а не «RUB». Считается один раз — сумм в ленте тысячи.
    let currencySymbol: String

    init(decimalSeparator: String, groupingSeparator: String, symbolPlacement: CurrencySymbolPlacement,
         currencyCode: String, locale: Locale) {
        self.decimalSeparator = decimalSeparator
        self.groupingSeparator = groupingSeparator
        self.symbolPlacement = symbolPlacement
        self.currencyCode = currencyCode
        self.locale = locale
        self.currencySymbol = Self.narrowSymbol(currencyCode: currencyCode, locale: locale)
    }

    init(option: NumberFormatOption, currencyCode: String, locale: Locale) {
        switch option {
        case .system:
            // Разделители берём у самой локали, а не по её идентификатору: так подхватывается
            // отдельный «Формат чисел» iOS (регион США + российский формат → «1 234,56»).
            let decimal = locale.decimalSeparator ?? "."
            var grouping = locale.groupingSeparator ?? ","
            if grouping.allSatisfy(\.isWhitespace) { grouping = Self.nbsp }
            self.init(decimalSeparator: decimal, groupingSeparator: grouping,
                      symbolPlacement: Self.systemPlacement(currencyCode: currencyCode, locale: locale),
                      currencyCode: currencyCode, locale: locale)
        case .spaceComma:
            self.init(decimalSeparator: ",", groupingSeparator: Self.nbsp, symbolPlacement: .after,
                      currencyCode: currencyCode, locale: locale)
        case .commaDot:
            self.init(decimalSeparator: ".", groupingSeparator: ",", symbolPlacement: .before,
                      currencyCode: currencyCode, locale: locale)
        case .dotComma:
            self.init(decimalSeparator: ",", groupingSeparator: ".", symbolPlacement: .after,
                      currencyCode: currencyCode, locale: locale)
        case .apostropheDot:
            self.init(decimalSeparator: ".", groupingSeparator: "’", symbolPlacement: .beforeSpaced,
                      currencyCode: currencyCode, locale: locale)
        }
    }

    /// Знаков после запятой у валюты приложения (ISO 4217: ₽ — 2, ¥ — 0).
    var fractionDigits: Int { MinorUnits.fractionDigits(for: currencyCode) }

    private static func narrowSymbol(currencyCode: String, locale: Locale) -> String {
        let sample = Decimal(0).formatted(
            Decimal.FormatStyle.Currency(code: currencyCode, locale: locale)
                .presentation(.narrow)
                .precision(.fractionLength(0))
        )
        let symbol = sample.filter { !$0.isNumber && !$0.isWhitespace && $0 != "-" && $0 != "\u{2212}" }
        return symbol.isEmpty ? currencyCode : symbol
    }

    /// Где система ставит символ валюты: форматируем «1» и смотрим, что раньше — цифра или символ.
    private static func systemPlacement(currencyCode: String, locale: Locale) -> CurrencySymbolPlacement {
        let sample = Decimal(1).formatted(
            Decimal.FormatStyle.Currency(code: currencyCode, locale: locale)
                .presentation(.narrow)
                .precision(.fractionLength(0))
        )
        let unsigned = sample.drop { $0 == "-" || $0 == "\u{2212}" || $0.isWhitespace }
        guard let first = unsigned.first, !first.isNumber,
              let digitIndex = unsigned.firstIndex(where: \.isNumber) else { return .after }
        let beforeDigit = unsigned[unsigned.index(before: digitIndex)]
        return beforeDigit.isWhitespace ? .beforeSpaced : .before
    }
}

/// Короткий список валют приложения (решение владельца 2026-11-21: не все ISO).
nonisolated enum CurrencyList {
    static let codes = [
        "RUB", "USD", "EUR", "GBP", "CHF", "CNY", "TRY", "AED", "THB",
        "KZT", "BYN", "UAH", "UZS", "KGS", "AMD", "GEL", "AZN", "RSD",
    ]

    /// Список для выбора; текущая валюта (например, из региона системы) всегда в нём есть.
    static func options(including current: String) -> [String] {
        codes.contains(current) ? codes : [current] + codes
    }

    /// Валюта по умолчанию — из региона системы (решение владельца 2026-11-21); нет региона — доллар.
    static func defaultCode(for locale: Locale) -> String {
        locale.region.flatMap { Locale(identifier: "und_\($0.identifier)").currency?.identifier }
            ?? locale.currency?.identifier
            ?? "USD"
    }

    /// «Российский рубль» на языке интерфейса.
    static func name(of code: String, locale: Locale) -> String {
        let name = locale.localizedString(forCurrencyCode: code) ?? code
        return name.prefix(1).uppercased(with: locale) + name.dropFirst()
    }
}
