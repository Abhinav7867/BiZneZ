import SwiftUI
import SwiftData

@main
struct BiZneZApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            SaleRecord.self,
            PurchaseRecord.self,
            ExpenseRecord.self,
            Customer.self,
            Product.self,
            BusinessAlert.self
        ])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [config])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            MainView()
                .frame(minWidth: 1100, minHeight: 700)
        }
        .modelContainer(sharedModelContainer)
        .windowStyle(.automatic)
        .commands {
            CommandGroup(replacing: .newItem) {}
        }
    }
}
