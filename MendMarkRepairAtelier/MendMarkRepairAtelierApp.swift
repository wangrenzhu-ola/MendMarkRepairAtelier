import SwiftUI

@main
struct MendMarkRepairAtelierApp: App {
    @StateObject private var store = RepairCaseStore()

    var body: some Scene {
        WindowGroup {
            AppView()
                .environmentObject(store)
        }
    }
}
