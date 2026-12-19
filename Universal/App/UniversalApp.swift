import SwiftUI
import SwiftData

@main struct UniversalApp: App {
    @State private var coordinator = AppCoordinator()
    @State private var dependencies = AppDependencies()
    @State private var foldabilityService = FoldabilityService()
    private static let isTestHost = ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    private let storage: ModelContainer? = {
        let schema = Schema([SavedLocationEntity.self])
        for temporary in isTestHost ? [true] : [false, true] {
            let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: temporary, cloudKitDatabase: .none)
            if let container = try? ModelContainer(for: schema, configurations: [configuration]) {
                return container
            }
        }
        return nil
    }()

    var body: some Scene {
        WindowGroup {
            if !Self.isTestHost {
                if let storage {
                    RootView()
                        .modelContainer(storage)
                        .environment(coordinator)
                        .environment(dependencies)
                        .environment(foldabilityService)
                } else {
                    StorageUnavailableView()
                }
            } else {
                EmptyView()
            }
        }
    }
}
