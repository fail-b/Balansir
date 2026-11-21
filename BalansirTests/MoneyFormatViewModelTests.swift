import Testing
import Foundation
@testable import Balansir

/// Формат чисел и валюта приложения во VM (задача 15): валюта новых записей, символ,
/// разделители в поле суммы, поиск по сумме с любым разделителем.
@Suite("Формат денег во VM")
@MainActor
struct MoneyFormatViewModelTests {

    private func makeAddEntry(entry: EntryModel? = nil, accounts: [AccountModel], categories: [CategoryModel] = [],
                              entryRepo: MockEntryRepository = MockEntryRepository(),
                              settings: MoneyFormatSettings) -> AddEntryViewModel {
        let accountRepo = MockAccountRepository()
        accountRepo.accounts = accounts
        let categoryRepo = MockCategoryRepository()
        categoryRepo.categories = categories
        return AddEntryViewModel(entry: entry, accountRepo: accountRepo, categoryRepo: categoryRepo, entryRepo: entryRepo,
                                 tagRepo: MockTagRepository(), counterpartyRepo: MockCounterpartyRepository(),
                                 locale: TestLocale.ru, formatSettings: settings)
    }

    @Test func новая_операция_в_валюте_приложения_а_не_счёта() async {
        let account = AccountModel.makeTest()          // счёт в RUB
        let category = CategoryModel.makeTest()
        let entryRepo = MockEntryRepository()
        let settings = MoneyFormatSettings.inMemory(locale: TestLocale.ru, currencyCode: "KZT")
        let vm = makeAddEntry(accounts: [account], categories: [category], entryRepo: entryRepo, settings: settings)
        await vm.load()
        vm.amountString = "150"
        vm.selectedAccount = account
        vm.selectedCategory = category
        await vm.save()
        #expect(entryRepo.savedEntry?.currency == "KZT")
        #expect(vm.currencySymbol == MoneyFormatter.symbol(.test(TestLocale.ru, currency: "KZT")))
    }

    @Test func редактируемая_операция_сохраняет_свою_валюту() async {
        let account = AccountModel.makeTest()
        let category = CategoryModel.makeTest()
        let entry = EntryModel.makeTest(type: .expense, amount: 750, from: account, category: category)  // RUB
        let entryRepo = MockEntryRepository()
        let settings = MoneyFormatSettings.inMemory(locale: TestLocale.ru, currencyCode: "USD")
        let vm = makeAddEntry(entry: entry, accounts: [account], categories: [category], entryRepo: entryRepo, settings: settings)
        await vm.load()
        await vm.save()
        // По валюте записи считаются минимальные единицы — при смене валюты приложения она не меняется.
        #expect(entryRepo.savedEntry?.currency == "RUB")
        #expect(vm.currencySymbol == "$")
    }

    @Test func поле_суммы_и_подписи_в_выбранном_формате_и_сразу_после_смены() async {
        let account = AccountModel.makeTest(initialBalance: Decimal(string: "1234.5")!)
        let settings = MoneyFormatSettings.inMemory(locale: TestLocale.ru)
        let vm = makeAddEntry(accounts: [account], settings: settings)
        await vm.load()
        vm.amountString = "1234.5"
        #expect(vm.formattedAmount.normalizedSpaces == "1 234,5")
        settings.numberFormat = .commaDot
        #expect(vm.formattedAmount == "1,234.5")
        #expect(vm.subtitle(for: account) == "\(account.name) · ₽1,234.50")
    }

    @Test func новый_счёт_в_валюте_приложения_символ_в_поле_баланса() async {
        let accountRepo = MockAccountRepository()
        let settings = MoneyFormatSettings.inMemory(locale: TestLocale.ru, currencyCode: "EUR")
        let vm = AccountFormViewModel(accountRepo: accountRepo, locale: TestLocale.ru, formatSettings: settings)
        vm.name = "Карта"
        _ = await vm.save()
        #expect(accountRepo.accounts.first?.currency == "EUR")
        #expect(vm.currencySymbol == "€")
    }

    @Test func онбординг_меняет_валюту_приложения() async {
        let accountRepo = MockAccountRepository()
        let settings = MoneyFormatSettings.inMemory(locale: TestLocale.ru)
        let vm = OnboardingViewModel(accountRepo: accountRepo, entryRepo: MockEntryRepository(),
                                     locale: TestLocale.ru, formatSettings: settings)
        #expect(vm.currencyCode == "RUB")          // по умолчанию — из региона
        vm.currencyCode = "GEL"
        #expect(settings.currencyCode == "GEL")
        await vm.skip()                            // «Наличные» — в выбранной валюте
        #expect(accountRepo.accounts.first?.currency == "GEL")
    }

    @Test func поиск_по_сумме_с_запятой_и_с_точкой() async {
        let match = EntryModel.makeTest(type: .expense, amount: Decimal(string: "2400.5")!)
        let other = EntryModel.makeTest(type: .expense, amount: 2400)
        let entryRepo = MockEntryRepository()
        entryRepo.entries = [match, other]
        let vm = HomeViewModel(accountRepo: MockAccountRepository(), categoryRepo: MockCategoryRepository(), entryRepo: entryRepo,
                               tagRepo: MockTagRepository(), counterpartyRepo: MockCounterpartyRepository(), locale: TestLocale.ru)
        await vm.load()
        vm.searchQuery = "2 400,5"
        #expect(vm.filteredEntries.map(\.id) == [match.id])
        vm.searchQuery = "2400.5"
        #expect(vm.filteredEntries.map(\.id) == [match.id])
    }
}
