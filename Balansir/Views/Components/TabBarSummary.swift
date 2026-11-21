import SwiftUI

/// Сводка рядом со свёрнутым таб-баром (`tabViewBottomAccessory`), см. дизайн-задание §3.
/// Две колонки «подпись над суммой»: основная слева, вторая справа.
/// Стекло и форму капсулы рисует система — здесь только содержимое.
struct TabBarSummary: View {
    /// Формат чисел и валюта приложения (задача 15).
    @Environment(\.moneyFormat) private var moneyFormat
    let selectedTab: AppTab
    let homeVM: HomeViewModel

    var body: some View {
        HStack(alignment: .center, spacing: Theme.Spacing.s) {
            content
        }
        .padding(.horizontal, Theme.Spacing.xl)
    }

    @ViewBuilder
    private var content: some View {
        switch selectedTab {
        case .home, .add:
            if homeVM.isSearchActive && !searchQueryEmpty {
                SummaryColumn(label: String(localized: "Found"), value: "\(homeVM.searchResultCount)", isPrimary: true)
                Spacer(minLength: Theme.Spacing.s)
                SummaryColumn(label: String(localized: "Expenses"), value: expenseString(homeVM.searchResultExpense), isPrimary: false)
            } else {
                SummaryColumn(label: String(localized: "Today"), value: expenseString(homeVM.todayExpense), isPrimary: true)
                Spacer(minLength: Theme.Spacing.s)
                SummaryColumn(label: homeVM.currentMonthName, value: expenseString(homeVM.monthExpense), isPrimary: false)
            }
        case .statistics:
            SummaryColumn(label: homeVM.currentMonthName, value: MoneyFormatter.format(homeVM.monthExpense, using: moneyFormat), isPrimary: true)
            Spacer(minLength: Theme.Spacing.s)
            SummaryColumn(label: String(localized: "Per day"), value: MoneyFormatter.format(homeVM.monthDailyAverage, using: moneyFormat), isPrimary: false)
        case .accounts:
            SummaryColumn(label: String(localized: "Total balance"), value: MoneyFormatter.balance(homeVM.totalBalance, using: moneyFormat), isPrimary: true)
            Spacer(minLength: 0)
        }
    }

    private var searchQueryEmpty: Bool {
        homeVM.searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func expenseString(_ amount: Decimal) -> String {
        "\u{2212}\(MoneyFormatter.format(amount, using: moneyFormat))"
    }

}

/// Колонка сводки: подпись (13, `ink2`) над суммой.
/// Основная — слева, сумма крупная `ink`; вторая — справа, сумма меньше и `ink2`.
private struct SummaryColumn: View {
    let label: String
    let value: String
    let isPrimary: Bool

    var body: some View {
        VStack(alignment: isPrimary ? .leading : .trailing, spacing: Theme.Spacing.xxs) {
            Text(label)
                .font(Theme.Font.summaryLabel)
                .foregroundStyle(Theme.Colors.ink2)
            Text(value)
                .font(isPrimary ? Theme.Font.summaryValue : Theme.Font.summarySecondary)
                .foregroundStyle(isPrimary ? Theme.Colors.ink : Theme.Colors.ink2)
                .minimumScaleFactor(Theme.Size.summaryMinScale)
        }
        .lineLimit(1)
        .accessibilityElement(children: .combine)
    }
}
