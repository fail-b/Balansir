import SwiftUI
import CoreData

@main
struct BalansirApp: App {
    private let persistence = PersistenceController.shared
    // Тема из Настроек (§4.8): меняется сразу, без перезапуска.
    @AppStorage(AppSettingsKey.appearance) private var appearance: AppearanceMode = .system
    /// Сплэш запуска: живёт весь процесс → показывается только при холодном старте.
    @State private var launchVM = LaunchViewModel()
    /// Формат чисел и валюта приложения (задача 15): один объект на приложение.
    @State private var formatSettings = MoneyFormatSettings()

    var body: some Scene {
        WindowGroup {
            RootView(
                launchVM: launchVM,
                accountRepo: CoreDataAccountRepository(context: persistence.container.viewContext),
                categoryRepo: CoreDataCategoryRepository(context: persistence.container.viewContext),
                entryRepo: CoreDataEntryRepository(context: persistence.container.viewContext),
                tagRepo: CoreDataTagRepository(context: persistence.container.viewContext),
                counterpartyRepo: CoreDataCounterpartyRepository(context: persistence.container.viewContext),
                formatSettings: formatSettings
            )
            .preferredColorScheme(appearance.colorScheme)
            // Смена формата или валюты в Настройках сразу перерисовывает все суммы.
            .environment(\.moneyFormat, formatSettings.format)
            .environment(formatSettings)
        }
    }
}
