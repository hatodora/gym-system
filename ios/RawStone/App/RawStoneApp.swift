import SwiftUI
import SwiftData
import os

@main
struct RawStoneApp: App {
    private let container: ModelContainer

    init() {
        do {
            container = try makeContainer(inMemory: false)
        } catch {
            fatalError("保存先を開けませんでした: \(error)")
        }
        do {
            try RoutineStore.seedIfNeeded(container.mainContext)
        } catch {
            Logger(subsystem: "dev.rawstone.RawStone", category: "Persistence")
                .error("初期データを入れられませんでした: \(error.localizedDescription)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(container)
    }
}
